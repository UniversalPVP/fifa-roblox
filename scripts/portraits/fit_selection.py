"""One-off neutral fit against the first 88-player Studio review.
Re-run on the same input images, never feed the adjusted renders back into
the fitter. PortraitFinish contains small deltas, no source images or names.
"""
import json
from pathlib import Path

base = Path('build/QA269')
def read(p):
    return json.loads(p.read_text(encoding="utf-8-sig"))

selection = read(Path(__file__).with_name('selection269.json'))
subjects = [uid for ids in selection.values() for uid in ids]
assert len(subjects) == len(set(subjects)) == 88
source = read(base.parent / 'QA265/photo_audit.json')
first = {}
for i in range(15, 21):
    first.update(read(base / 'Reperes' / f'Finitions{i:03}.json')['metrics'])
assert set(first) == set(subjects)
# The photograph does not establish profile depth. Avoid moving the jaw in Z,
# turning a smile into lip volume, or baking yaw into the eye corners.
def delta(uid):
    target = source[uid]['metrics']
    shot = first[uid]
    def correct(k, gain, bound, bias=0):
        amount = (target[k]-shot[k]-bias)*gain
        return round(max(-bound,min(bound,amount)))
    # Unit steps decoded by PortraitContours. Dampen the lower edge when
    # a beard or the raised cheek of a smile distorts the observed width.
    h = correct('eyeToChin',230,17,0.008)
    eye = correct('eyeSpacing',190,7)
    span = correct('eyeWidth',435,14)
    ala = correct('noseWidth',380,15)
    lip = correct('mouthWidth',285,22)
    tip = correct('noseY',110,6)
    mouth = correct('mouthY',170,8)-round(0.35*h)
    cheek = correct('jaw45',80,6,-.015)
    jaw = correct('jaw65',117,10,-.026)
    chin = correct('jaw80',108,13,-.028)
    point = correct('jaw90',64,7,-.022)
    if uid == 'J418560':
        h, jaw, chin, point, lip = 20, -7, -6, -4, 17
    if uid == 'J342229':
        h, jaw, chin, point, lip = 3, -2, -7, -6, 14
    if uid == 'S137-07':
        h, jaw, chin, point = 10, -5, -12, -6
    return h,eye,span,ala,lip,tip,mouth,cheek,jaw,chin,point

lines = ['-- Studio comparison offsets. Units and limits in PortraitContours.',
         '-- Height, eye separation, lid span, nostrils, lips, nose and lip height,',
         '-- cheek, mandibular angle, lower jaw, chin. Never applied to the pilot.',
         'return table.freeze({']
for uid in sorted(subjects):
    if uid != 'J1004725':
        values = ', '.join(map(str,delta(uid)))
        lines.append(f'\t["{uid}"] = {{ {values} }},')
lines.append('})')
# Legacy eleven-column review. Only fit_clubs.py writes the live sixteen-column table.
Path('build/QA269/PortraitFinish-legacy.luau').write_text('\n'.join(lines)+'\n', encoding='utf8')
