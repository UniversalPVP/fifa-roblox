"""Paired colour checks on the selected IDs, offline and at one Studio light.
Report reflected RGB, not an absolute skin colour or a likeness grade.
"""
import json
from pathlib import Path
import cv2 as cv
import numpy as np
from PIL import Image,ImageOps
from analyse import face,read

root=Path('build/QA269')
def load(p):
    return json.loads(p.read_text(encoding="utf-8-sig"))
def rgb(im):
    return cv.cvtColor(cv.imread(str(im)),cv.COLOR_BGR2RGB)

def patches(im):
    h,w=im.shape[:2]
    faces=face.detect(read(im)).face_landmarks
    if len(faces)!=1:
        return None
    p=np.array([[a.x*w,a.y*h] for a in faces[0]])
    span=np.linalg.norm(p[454]-p[234])
    def sample(center,r=.036):
        x,y=np.round(center).astype(int)
        k=max(1,round(span*r))
        part=im[max(0,y-k):y+k+1,max(0,x-k):x+k+1].reshape(-1,3)
        return np.median(part,axis=0)
    # Parallel patches below each eye, at the glabella and the middle
    # forehead. Reject strongly shaded pores and specular peaks by rank.
    skin=np.stack([sample(p[j]) for j in (118,347,101,330,50,280,151,108,337,197,4)])
    light=np.median(skin[np.argsort(skin[:,1])[4:8]],axis=0)
    def shade(group):
        c=np.stack([sample(q,.021) for q in group])
        return np.median(c,axis=0).round().astype(int).tolist()
    upper=shade([p[a]*.52+p[b]*.48 for a,b in [(39,98),(269,327),(37,2),(267,2)]])
    chin=shade([p[17]*.38+p[j]*.62 for j in (152,148,377)])
    sides=shade([p[j]*.65+p[a]*.35 for j,a in [(136,61),(150,61),(365,291),(379,291)]])
    return dict(skin=light.round().astype(int).tolist(),moustache=upper,chin=chin,jaw=sides)

def compare(before, after):
    """Keep the original photo fixed. Do not mix in failed detections."""
    assert before.keys() == after.keys()
    def errors(item):
        source, shot = item['ref'], item['shot']
        def ratio(sample, field):
            return sum(sample[field]) / sum(sample['skin'])
        return [sum(abs(a-b) for a,b in zip(source['skin'],shot['skin'])) / 3] + [
            abs(ratio(source,k)-ratio(shot,k)) for k in ('moustache','chin','jaw')
        ]
    pairs = []
    for uid, item in before.items():
        other = after[uid]
        if all(x['ref'] and x['shot'] for x in (item,other)):
            assert item['photo'] == other['photo'] and item['ref'] == other['ref'], uid
            pairs.append((errors(item),errors(other)))
    assert pairs, 'No comparable renders'
    values = np.asarray(pairs)
    stats = {'pairs': len(pairs)}
    for i, key in enumerate(('skin','moustache','chin','jaw')):
        a,b = values[:,:,i].T
        stats[key] = dict(before=round(float(a.mean()),4),after=round(float(b.mean()),4),
                          improved=int((b+1e-5<a).sum()),worse=int((b>a+1e-5).sum()))
    return stats

def main():
    roster=load(root/'Inventaire.json')
    target=load(Path(__file__).with_name('selection269.json'))
    ids=set(sum(target.values(),[]))
    images={}
    for m in sorted((root/'Finitions').glob('???.json')):
        if int(m.stem)<21:continue
        for i,row in enumerate(load(m)): images[row[0]]=(m,i)
    assert ids==images.keys()
    cache={}
    out={}
    for uid in sorted(ids):
        subject=roster[uid]
        ref=None
        for photo in dict.fromkeys([subject['best']]+subject['photos']):
            with Image.open(photo) as raw:
                im=ImageOps.exif_transpose(raw).convert('RGB')
                im.thumbnail((1300,1300))
                ref=patches(np.asarray(im))
                if ref:break
        m,i=images[uid]
        if m not in cache:cache[m]=rgb(m.with_suffix('.jpg'))
        img=cache[m]
        h,w=img.shape[:2]
        y,x=divmod(i,3)
        close=img[round(y*h/5):round((y+1)*h/5), round(4*x*w/12):round((4*x+1)*w/12)]
        shot=patches(np.ascontiguousarray(close))
        out[uid]=dict(ref=ref,shot=shot,photo=Path(photo).name if ref else None,studio=m.stem)
    (root/'Skin88.json').write_text(json.dumps(out))
    print(sum(bool(x['ref'] and x['shot']) for x in out.values()),'paired')
    baseline = root / 'SkinAvant88.json'
    if baseline.is_file():
        report = compare(load(baseline),out)
        (root/'Nuances.json').write_text(json.dumps(report,indent=2))
        print(report)
if __name__=='__main__':main()
