"""Inspect the owner's palette outside Studio. No network, no player images or names in the output.

Run from the original workspace root after extracting the pack to build/QA277/Pack.
Requires NumPy, Pillow and Node. The only JS loaded from the pack is the known standalone
geometry generator checked below, to regenerate model 16 with zero free length.
"""

import csv
import gzip
import hashlib
import itertools
import json
import math
import struct
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

Q = Path("build/QA277")
P = Q / "Pack"
OUT = Q / "PackQA"
OUT.mkdir(exist_ok=True)
PRIOR = Path("build/QA276")
data = json.loads((P / "Affectations.json").read_bytes())
atelier = (P / "Atelier-Coiffures.html").read_text(encoding="utf-8")
head = json.JSONDecoder().raw_decode(atelier.split("const HEAD=", 1)[1])[0]
grid = json.loads((P / "Source/Crane.json").read_bytes())
gen = (P / "Source/Maillages.js").read_text(encoding="utf-8")
assert (
    hashlib.sha256(gen.encode()).hexdigest()
    == "60ad142261ff9a81e150c89d7a83b3384d0bb65aca5127f96c0a91d4c5fa9a56"
)
assert gen in (P / "Export.js").read_text(encoding="utf-8") and gen in atelier
assert head["grid"] == grid["grid"] and len(head["grid"]) == 60 * 19 * 3
assert len(data["styles"]) == 21 and len(data["players"]) == 3967
standalone = "const HEAD=" + json.dumps(grid) + ";\n" + gen + "\n"
standalone += "const options={...baseOptions('p'),length:0};process.stdout.write(glb(hairstyle(options),'16_0',options));"
(OUT / "16_longueur0.glb").write_bytes(
    subprocess.check_output(["node", "-"], input=standalone.encode())
)


def glb(f):
    b = f.read_bytes()
    magic, ver, n, size, tag = struct.unpack_from("<5I", b)
    assert (magic, ver, n, tag) == (0x46546C67, 2, len(b), 0x4E4F534A)
    j = json.loads(b[20 : 20 + size])
    assert len(j["nodes"]) == 1 and not (set(j["nodes"][0]) - {"name", "mesh"})
    m = j["meshes"][0]
    prim = m["primitives"][0]
    assert len(m["primitives"]) == 1 and len(j["meshes"]) == 1

    def read(index, dtype, count):
        acc = j["accessors"][index]
        view = j["bufferViews"][acc["bufferView"]]
        assert "byteStride" not in view and "sparse" not in acc
        pos = 28 + size + view["byteOffset"] + acc.get("byteOffset", 0)
        return np.frombuffer(b, dtype, acc["count"] * count, pos).reshape(-1, 3)

    p, n, c = [read(prim["attributes"][k], "<f4", 3) for k in ["POSITION", "NORMAL", "COLOR_0"]]
    fcs = read(prim["indices"], "<u2", 1)
    assert p.shape == n.shape == c.shape and fcs.max() < len(p)
    assert np.isfinite([p, n, c]).all() and c.min() >= 0 and c.max() <= 1
    rgb = np.where(c < 0.0031308, 12.92 * c, 1.055 * (c ** (1 / 2.4)) - 0.055) * 255
    return {"p": p, "n": n, "i": fcs, "c": rgb, "opts": m["extras"]}


def axe01():
    body = (PRIOR / "base.obj").read_text()
    p = np.array([list(map(float, x.split()[1:])) for x in body.splitlines() if x.startswith("v ")])
    for name, t in (
        ("caucasian-male-young", 0.61),
        ("asian-male-young", 0.14),
        ("african-male-young", 0.25),
        ("chin-bones-incr", 0.21),
        ("l-cheek-bones-incr", 0.17),
        ("r-cheek-bones-incr", 0.17),
        ("l-ear-scale-decr", 0.26),
        ("r-ear-scale-decr", 0.26),
        ("l-cheek-volume-decr", 0.12),
        ("r-cheek-volume-decr", 0.12),
        ("chin-prominent-incr", 0.16),
        ("chin-width-incr", 0.15),
        ("head-square", 0.13),
        ("mouth-scale-horiz-incr", 0.08),
    ):
        for line in gzip.decompress((PRIOR / (name + ".gz")).read_bytes()).decode().splitlines():
            if line and line[0].isdigit():
                i, x, y, z = line.split()
                p[int(i)] += np.array([float(x), float(y), float(z)]) * t
    joint = body.split("\ng joint-l-eye\n")[1].split("\ng ")[0]
    ids = [
        int(item.split("/")[0]) - 1
        for row in joint.splitlines()
        if row.startswith("f ")
        for item in row.split()[1:]
    ]
    return p - [0, p[ids, 1].mean(), 0.54]


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-10)


def obj(f, base):
    raw = f.read_text()
    assert "CC0" in raw[:500]
    lines = raw.splitlines()
    verts = np.array([list(map(float, row.split()[1:])) for row in lines if row.startswith("v ")])
    uv = np.array([list(map(float, row.split()[1:3])) for row in lines if row.startswith("vt ")])
    conf = f.with_suffix(".mhclo").read_text()
    desc = np.array(
        [
            list(map(float, row.split()))
            for row in conf.split("verts 0")[1].splitlines()
            if len(row.split()) == 9
        ]
    )
    assert len(desc) == len(verts)
    scale = []
    for ax, name in enumerate("xyz"):
        i, j, z = conf.split(name + "_scale ")[1].splitlines()[0].split()
        scale.append(abs(base[int(i), ax] - base[int(j), ax]) / float(z))
    pos = (base[desc[:, :3].astype(int)] * desc[:, 3:6, None]).sum(axis=1) + desc[:, 6:] * scale
    tri = []
    for row in lines:
        if row.startswith("f "):
            idx = [tuple(int(s) - 1 for s in word.split("/")[:2]) for word in row.split()[1:]]
            for i in range(1, len(idx) - 1):
                tri.append([idx[0], idx[i], idx[i + 1]])
    ids = np.array(tri)
    faces = ids[:, :, 0]
    a, b, c = np.moveaxis(pos[faces], 1, 0)
    fn = np.cross(b - a, c - a)
    norm = np.zeros_like(pos)
    for i in range(3):
        np.add.at(norm, faces[:, i], fn)
    texpath = f.parent / f.with_suffix(".mtl").read_text().split("map_Kd ")[1].strip()
    assert texpath.resolve().parent == f.parent.resolve()
    with Image.open(texpath) as tex:
        assert tex.mode == "RGBA"
        w, h = tex.size
        rgba = tex.tobytes()
    return {
        "p": pos,
        "n": unit(norm),
        "i": faces,
        "uv": uv[ids[:, :, 1]],
        "tex": (w, h, rgba),
        "raw": verts,
    }


# One GLB component per braid. All the source-base rings have eight sides.
def split(m):
    assert m["opts"]["style"] in ("q", "p") and not m["opts"].get("lite")
    p, c, i = m["p"], m["c"], m["i"]
    assert len(p) >= 841
    offsets = np.arange(len(p))
    np.maximum.at(offsets, i[:, 0], i.max(axis=1))
    np.maximum.at(offsets, i[:, 1], i.max(axis=1))
    np.maximum.at(offsets, i[:, 2], i.max(axis=1))
    ends = np.flatnonzero(np.maximum.accumulate(offsets) == np.arange(len(p))) + 1
    assert ends[0] == 841
    return [
        (p[a:b].reshape(-1, 8, 3).astype(float), c[a:b].reshape(-1, 8, 3).astype(float))
        for a, b in itertools.pairwise(ends)
    ]


def arc(points):
    return np.r_[0, np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))]


def variation(reference, test, k):
    ref = split(reference)
    current = split(test)
    assert len(ref) == len(current)
    vals = {}
    for (p, c), (q, d) in zip(ref, current):
        for key, err in {
            "racine": np.linalg.norm(p[0] - q[0], axis=1),
            "diametre": np.abs(
                np.linalg.norm(p[0] - np.roll(p[0], 4, 0), axis=1)
                - np.linalg.norm(q[0] - np.roll(q[0], 4, 0), axis=1)
            ),
            "centres_attaches": np.linalg.norm(p[:k].mean(axis=1) - q[:k].mean(axis=1), axis=1),
            "surface_attachee": np.linalg.norm(p[:k] - q[:k], axis=2),
            "couleur_attachee": np.abs(c[:k] - d[:k]),
        }.items():
            vals[key] = max(vals.get(key, 0), float(np.max(err)))
    lengths = np.array([arc(p[k - 1 :].mean(axis=1))[-1] for p, c in current])
    lenref = np.array([arc(p[k - 1 :].mean(axis=1))[-1] for p, c in ref])
    vals["nombre"] = len(ref)
    vals["longueur_moyenne"] = float(np.mean(lengths))
    vals["erreur_ratio_max"] = float(
        np.max(np.abs(lengths / lenref - test["opts"]["length"] * 0.01))
    )
    return vals


def trim(reference, longest, factor):
    """Keep identical sections through the last attachment. Cut the *same* curved free path."""
    opts = reference["opts"]
    k = 8 if opts["style"] == "q" else 57
    points = list(reference["p"][:841])
    shades = list(reference["c"][:841])
    indices = list(reference["i"][:1620])
    positions = split(reference)
    for (p, c), (far, _) in zip(positions, split(longest)):
        start = len(points)
        points.extend(p[:k].reshape(-1, 3))
        shades.extend(c[:k].reshape(-1, 3))
        base = p[k - 1].mean(axis=0)
        line = far[k - 1 :].mean(axis=1)
        line[0] = base
        # Bend the innermost locks away from the neutral eye line once,
        # on the master curve. The only parameter changed by an individual trim
        # below is distance along this already fitted guide.
        if k == 8 and base[2] > 0.77:
            t = np.clip(arc(line) / 0.575, 0, 1)
            ease = t * t * (3 - 2 * t)
            angle = np.sign(base[0]) * 0.218 * ease
            x, z = line[:, 0].copy(), line[:, 2].copy()
            line[:, 0] = x * np.cos(angle) + z * np.sin(angle)
            line[:, 2] = z * np.cos(angle) - x * np.sin(angle)
        dist = arc(line)
        length = dist[-1] * factor / 1.52
        # The attached curves are copied without recomputing either their frames or tints.
        if factor > 0:
            assert opts["style"] == "q" and length <= dist[-1] + 1.0e-7
            a = unit(p[k - 1, 0] - base)
            angles = np.arange(8) * math.pi / 4
            radius = np.linalg.norm(p[k - 1, 0] - base) / (0.93 + 0.26 * math.cos(1.65 * (k - 1)))
            steps = np.r_[dist[1:][dist[1:] < length - 1.0e-7], length]
            for d in steps:
                t = np.searchsorted(dist, d, side="left").clip(1, len(dist) - 1)
                w = (d - dist[t - 1]) / (dist[t] - dist[t - 1])
                center = line[t - 1] * (1 - w) + line[t] * w
                along = unit(line[min(t + 1, len(dist) - 1)] - line[t - 1])
                a = unit(a - (a @ along) * along)
                b = np.cross(along, a)
                u = np.clip((length - d) / 0.081, 0, 1)
                taper = 0.34 + 0.66 * u * u * (3 - 2 * u)
                tw = 0.93 + 0.26 * np.cos(3 * angles + 1.65 * (k - 1) + d * 50)
                ring = center + radius * taper * tw[:, None] * (
                    np.cos(angles[:, None]) * a + np.sin(angles[:, None]) * b
                )
                points.extend(ring)
                shades.extend((tw**2)[:, None] * c[k - 1].mean(axis=0)[None, :] * (0.8 + 0.2 * u))
        for j in range(1, 7):
            indices.append((start, start + j + 1, start + j))
        for prev in range(start, len(points) - 8, 8):
            for j in range(8):
                a = prev + j
                b = prev + (j + 1) % 8
                indices.extend([(a, b, a + 8), (b, b + 8, a + 8)])
        end = len(points) - 8
        for j in range(1, 7):
            indices.append((end, end + j, end + j + 1))
    pos = np.array(points)
    faces = np.array(indices)
    norm = np.zeros_like(pos)
    a, b, c = np.moveaxis(pos[faces], 1, 0)
    fn = np.cross(b - a, c - a)
    for i in range(3):
        np.add.at(norm, faces[:, i], fn)
    return {
        "p": pos,
        "n": unit(norm),
        "c": np.array(shades),
        "i": faces,
        "opts": {**opts, "length": round(100 * factor)},
    }


# Software rasterisation of the source GLB/OBJ geometry. Orthographic camera,
# same scale, no smoothing of outlines or skin retouch, nearest-sampled diffuse alpha.
RASTER = r"""
const fs=require("node:fs");
const m=JSON.parse(fs.readFileSync(0,'utf-8'));
const items=m.parts;
const {sin,cos,max,min,pow,abs}=Math;
const size=m.size;
const rgba=m.tex?Buffer.from(m.tex,'base64'):null;
const output=Buffer.alloc(size*size*4);
let depth=new Float32Array(size*size);
for(let [yaw,pitch] of m.views){
  output.fill(0);depth.fill(-Infinity)
  const c=cos(yaw),s=sin(yaw),u=cos(pitch),v=sin(pitch);
  const k=size/m.span
  for(let {p,i,n,col,uv} of items){
    let a=new Float32Array(p.length), b=new Float32Array(p.length), face=!col&&!uv;
    for(let j=0;j<p.length;j+=3){
      let x=p[j],y=p[j+1]-m.center,z=p[j+2],z0=z*c-x*s;
      a[j]=size/2+k*(x*c+z*s);a[j+1]=size/2-k*(u*y-v*z0);a[j+2]=u*z0+v*y;
      let ax=n[j]*c+n[j+2]*s,rz=n[j+2]*c-n[j]*s,ay=n[j+1]*u-rz*v,az=rz*u+n[j+1]*v;
      if(uv&&az<0){ax=-ax;ay=-ay;az=-az}
      let diffuse=.45+.60*max(0,-.52*ax+.64*ay+.56*az)+.11*ay;
      let rim=pow(max(0,.82*ax+.45*ay-.35*az),3)*.65;
      let spec=pow(max(0,-.29*ax+.32*ay+.90*az),face?20:9);
      let high=(face?11:15)*spec+(face?16:51)*rim;
      if(uv){b[j]=diffuse;b[j+1]=high}
      else for(let h=0;h<3;h++)b[j+h]=(face?[182,164,145][h]:col[j+h])*diffuse+high+(face?0:4);
    }
    for(let l=0;l<i.length;l+=3){
      let r=i[l]*3,t=i[l+1]*3,q=i[l+2]*3,px=a[r],py=a[r+1],dx=a[t]-px,dy=a[t+1]-py,ex=a[q]-px,ey=a[q+1]-py;
      let det=dx*ey-dy*ex;
      if(abs(det)<1e-8)continue;
      let x0=max(0,Math.ceil(px+min(0,dx,ex))),x1=min(size-1,Math.floor(px+max(0,dx,ex)));
      let y0=max(0,Math.ceil(py+min(0,dy,ey))),y1=min(size-1,Math.floor(py+max(0,dy,ey)));
      for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++){
        let A=((x-px)*ey-(y-py)*ex)/det;if(A<0||A>1)continue;
        let B=((y-py)*dx-(x-px)*dy)/det;if(B<0||A+B>1)continue;
        let W=1-A-B,j=x+y*size,z=W*a[r+2]+A*a[t+2]+B*a[q+2];
        if(z<depth[j])continue;
        if(uv){
          let off=2*l,tx=W*uv[off]+A*uv[off+2]+B*uv[off+4],ty=W*uv[off+1]+A*uv[off+3]+B*uv[off+5]
          let sample=(Math.floor((tx-Math.floor(tx))*m.tw)+m.tw*Math.floor((1-ty-Math.floor(1-ty))*m.th))*4;
          if(rgba[sample+3]<102)continue;
          let gain=W*b[r]+A*b[t]+B*b[q], high=W*b[r+1]+A*b[t+1]+B*b[q+1];
          for(let d=0;d<3;d++)output[j*4+d]=min(255,max(0,rgba[sample+d]*gain+high+5));
        }else for(let d=0;d<3;d++)output[j*4+d]=min(255,max(0,W*b[r+d]+A*b[t+d]+B*b[q+d]));
        output[j*4+3]=255;depth[j]=z;
      }
    }
  }
  process.stdout.write(Buffer.from(output));
}
"""

views = [
    (0, 0.045),
    (0.7, 0.12),
    (math.pi * 0.5, 0.06),
    (-math.pi * 0.5, 0.06),
    (math.pi, 0.12),
    (0, 1.51),
]
names = ["Face", "Trois quarts", "Profil 1", "Profil 2", "Nuque", "Sommet"]


def render(m, angles=views, size=210, span=3.33, center=0.1):
    import base64

    args = {"parts": [], "views": angles, "size": size * 2, "span": span, "center": center}
    for part in [*head["parts"], m]:
        z = {k: np.asarray(part[k]).reshape(-1).tolist() for k in ("p", "i", "n")}
        if "c" in part and len(part["c"]):
            z["col"] = np.asarray(part["c"]).reshape(-1).tolist()
        if "tex" in part:
            args["tw"], args["th"], rgba = part["tex"]
            args["tex"] = base64.b64encode(rgba).decode()
            z["uv"] = part["uv"].reshape(-1).tolist()
        args["parts"].append(z)
    raw = subprocess.check_output(
        ["node", "-e", RASTER], input=json.dumps(args, separators=(",", ":")).encode()
    )
    n = size**2 * 16
    assert len(raw) == n * len(angles)
    return [
        Image.frombytes("RGBA", (size * 2, size * 2), raw[i : i + n]).resize(
            (size, size), Image.Resampling.LANCZOS
        )
        for i in range(0, len(raw), n)
    ]


def font(size, bold=False):
    return ImageFont.truetype(
        "C:/Windows/Fonts/" + ("segoeuib" if bold else "segoeui") + ".ttf", size
    )


def canvas(w, h, topic, title, sub):
    im = Image.new("RGB", (w, h), (12, 26, 29))
    d = ImageDraw.Draw(im)
    d.text(
        (32, 17),
        "PLEIN AXE    /    " + topic.upper() + "    •    RENDUS 3D HORS STUDIO",
        font=font(17, True),
        fill="#68e5b3",
    )
    d.text((30, 46), title, font=font(36, True), fill="#eaf4f5")
    d.text((33, 103), sub, font=font(19), fill="#b1c4c6")
    return im, d


def tile(im, d, x, y, item):
    d.rectangle((x, y, x + item.width - 1, y + item.height - 1), fill=(43, 65, 72))
    im.paste(item, (x, y), item)


def sheet(path, kind, meshes, sub):
    w = 227
    hh = w + 6
    im, d = canvas(
        310 + 6 * hh,
        199 + len(meshes) * hh,
        kind,
        path.replace("_", " ").replace("Detail", "Détail").replace("Leger", "Léger"),
        sub,
    )
    for index, name in enumerate(names):
        d.text((280 + hh * index + 10, 146), name, font=font(19, True), fill="#eaf4f5")
    for row, (label, m) in enumerate(meshes):
        y = 180 + hh * row
        d.text((30, y + w * 0.33), label, font=font(17, True), fill="#eaf4f5")
        d.text(
            (30, y + w * 0.33 + 33),
            f"{len(m['i']):,} triangles".replace(",", " "),
            font=font(16),
            fill="#83cdb3",
        )
        if m["p"][:, 1].min() < -1.7:
            d.text((30, y + w * 0.33 + 64), "Détail du haut", font=font(15), fill="#b1c4c6")
        for i, t in enumerate(render(m, size=w, span=3.42)):
            tile(im, d, 280 + i * hh, y, t)
    im.save(OUT / (path + ".png"))
    print(path, flush=True)


def trio(path, models, topic, subtitle, caption):
    w = 495
    im, d = canvas(
        3 * w + 76,
        2 * w + 282,
        topic,
        path.replace("_", " ").replace("corrigees", "corrigées").replace("plaquees", "plaquées"),
        subtitle,
    )
    for i, (label, m) in enumerate(models):
        x = 30 + (w + 8) * i
        d.text((x + 4, 141), label, font=font(21, True), fill="#ffffff")
        d.text(
            (x + w - 7, 146),
            f"{len(m['i']):,} triangles".replace(",", " "),
            anchor="ra",
            font=font(16),
            fill="#9dc7bc",
        )
        for j, t in enumerate(
            render(m, angles=[(0.67, 0.065), (2.77, 0.27)], size=w, span=3.80, center=-0.07)
        ):
            tile(im, d, x, 184 + j * (w + 8), t)
    d.text((31, 2 * w + 215), caption, font=font(20, True), fill="#68e5b3")
    im.save(OUT / (path + ".png"))


def csvrow(f, m):
    p = m["p"]
    faces = m["i"]
    raw = m.get("raw", p)
    a, b, c = np.moveaxis(p[faces], 1, 0)
    deg = int(np.count_nonzero(np.linalg.norm(np.cross(b - a, c - a), axis=1) < 1.0e-11))
    dims = [*raw.min(0), *raw.max(0), *p.min(0), *p.max(0)]
    out = [
        str(f.relative_to(P)),
        m.get("opts", {}).get("style", ""),
        len(p),
        len(faces),
        deg,
        *[f"{x:.5f}" for x in dims],
    ]
    if "c" in m:
        out += [
            "COLOR_0",
            *np.round(m["c"].min(0)).astype(int),
            *np.round(m["c"].max(0)).astype(int),
        ]
    else:
        out += ["UV RGBA", *([""] * 6)]
    return out


def summary():
    meta = []
    for kind in ["Detail", "Leger", "Exemples"]:
        models = []
        for f in sorted((P / kind).glob("*.glb")):
            m = glb(f)
            code = m["opts"]["style"]
            desc, _, num = data["styles"][code]
            if kind != "Exemples":
                assert f.stem.startswith(num)
                label = num[:2] + "  " + desc
            else:
                label = (
                    f.stem.split("_")[0] + "  " + num[:2]
                    if "_" in f.stem and f.name.startswith("J")
                    else f.stem
                )
            models.append((label, m))
            meta.append(csvrow(f, m))
        for i in range(0, len(models), 5):
            rows = models[i : i + 5]
            sheet(
                f"{kind}_{i + 1:02d}-{i + len(rows):02d}",
                "Palette fournie",
                rows,
                "Crâne neutre AXE-01    •    Échelle commune    •    Couleurs de sommets en sRGB    •    Lumière et caméra fixes",
            )
    base = axe01()
    models = []
    for f in sorted((P / "MakeHuman").glob("**/*.obj")):
        model = obj(f, base)
        meta.append(csvrow(f, model))
        models.append((f.stem, model))
    for i in [0, 5]:
        sheet(
            f"MakeHuman_{i + 1:02d}-{i + 5:02d}",
            "MakeHuman CC0",
            models[i : i + 5],
            "Recalage au crâne AXE-01 par les coordonnées .mhclo    •    Textures RGBA    •    Opacité découpée au seuil de 40 %",
        )
    long = [(label, m) for label, m in models if m["p"][:, 1].min() < -1.65]
    if long:
        tot = max(3.5, max(float(np.ptp(m["p"][:, 1])) for label, m in long) + 0.85)
        im, d = canvas(
            1600,
            177 + len(long) * 390,
            "MakeHuman CC0",
            "Vérification des longueurs",
            "Ensemble de la chevelure, de face, des deux profils et de dos. Les proportions de chaque modèle sont conservées.",
        )
        for i, (label, m) in enumerate(long):
            px = 380
            d.text((36, 154 + 390 * i), label, font=font(17, True), fill="#eaf4f5")
            for k, t in enumerate(
                render(
                    m,
                    angles=[views[t] for t in [0, 2, 3, 4]],
                    size=px,
                    span=tot,
                    center=1.6 - tot * 0.5,
                )
            ):
                tile(im, d, 28 + k * 388, 173 + i * 390, t)
        im.save(OUT / "MakeHuman_Longueurs.png")
    with (OUT / "mesures.csv").open("w", encoding="utf-8-sig", newline="") as handle:
        wr = csv.writer(handle, delimiter=";")
        wr.writerow(
            [
                "fichier",
                "style",
                "sommets",
                "triangles",
                "degeneres",
                *[
                    status + edge + axis
                    for status in ("brut", "adapte")
                    for edge in ("Min", "Max")
                    for axis in "XYZ"
                ],
                "sourceCouleur",
                "Rmin",
                "Vmin",
                "Bmin",
                "Rmax",
                "Vmax",
                "Bmax",
            ]
        )
        wr.writerows(meta)
    return meta


def lengths():
    src = [
        glb(P / "Exemples/Tresses_38.glb"),
        glb(P / "Detail/17_Tresses_libres.glb"),
        glb(P / "Exemples/Tresses_152.glb"),
    ]
    corr = [trim(src[1], src[2], x) for x in [0.38, 1, 1.52]]
    plated = glb(P / "Detail/16_Plaquees.glb")
    plates = [glb(OUT / "16_longueur0.glb"), plated, trim(plated, plated, 0)]
    result = {}
    for label, models, k in [
        ("17_source", src, 8),
        ("17_courbe", corr, 8),
        ("16_plaquees", plates, 57),
    ]:
        checks = [variation(models[1], m, k) for m in models]
        assert all(t["racine"] == 0 and t["diametre"] == 0 for t in checks)
        if label == "17_courbe":
            assert all(
                t["surface_attachee"] == 0
                and t["couleur_attachee"] == 0
                and t["erreur_ratio_max"] < 1.0e-6
                for t in checks
            )
        if label == "16_plaquees":
            assert checks[2]["surface_attachee"] == 0 and checks[2]["longueur_moyenne"] == 0
        result[label] = checks
    print(json.dumps(result, ensure_ascii=False), flush=True)
    (OUT / "ancrages.json").write_text(json.dumps(result, indent=2), encoding="utf-8")
    trio(
        "17_Tresses_du_pack",
        list(zip(["38 %", "100 %", "152 %"], src)),
        "Pack original",
        "Modèle 17    •    Vues fixes à 38° et 159°    •    Fichiers GLB fournis    •    32 tresses",
        "Les 32 racines sont fixes. Le cadre du dernier anneau et l’espacement des torsions varient avec la longueur.",
    )
    trio(
        "17_Longueurs_corrigees",
        list(zip(["38 %", "100 %", "152 %"], corr)),
        "Essai sur courbes",
        "Modèle 17    •    Vues fixes à 38° et 159°    •    Retombées frontales écartées    •    32 tresses",
        "0 déplacement sur les 2 048 sommets des ancrages. La retombée est coupée à distance constante le long de la courbe.",
    )
    trio(
        "16_Tresses_plaquees",
        list(zip(["0 %   ·   Pack", "100 %   ·   Pack", "0 %   ·   Courbe figée"], plates)),
        "Essai sur courbes",
        "Modèle 16    •    Vues fixes à 38° et 159°    •    Huit rangées par défaut    •    Dernière pointe arrêtée à la nuque",
        "À 0 %, l’essai de droite conserve les 3 648 sommets de la partie plaquée. Une fermeture remplace la longueur libre.",
    )


def report():
    def image(stem, desc):
        with Image.open(OUT / (stem + ".png")) as photo:
            width, height = photo.size
            photo.verify()
        return f'<figure><a href="{stem}.png"><img width="{width}" height="{height}" loading="lazy" src="{stem}.png" alt="{desc}"></a><figcaption>{desc}</figcaption></figure>'

    sheet_pairs = [
        (
            "01-05",
            "Rasage, coupe courte, frange texturée, mèche relevée et raie",
            "Le 01 forme une calotte uniforme. Le crâne apparaît par petits points au sommet de sa version légère. Les pointes du 02 restent isolées près des tempes. Le 03 demande une frange moins régulière. Le 04 monte très haut et reste raide. Le 05 donne une bonne direction de raie, avec des côtés trop épais pour un dégradé.",
        ),
        (
            "06-10",
            "Franges et longueurs",
            "Le 06 répète ses pointes. Le 07 gonfle trop au sommet. Les 08, 09 et 10 ont une rupture de volume entre la masse et les retombées, surtout de profil et de dos.",
        ),
        (
            "11-15",
            "Chignon et boucles",
            "Le 11 répète les boucles du chignon. Le 12 donne une silhouette intéressante au-dessus des tempes, mais la nuque reste trop lisse. Le 13 tranche net au-dessus des oreilles. Le 14 semble creux au milieu vu du dessus. Le 15 a peu de boucles isolées à l’avant.",
        ),
        (
            "16-20",
            "Tresses, vanilles et locks",
            "Sur le 16 léger, quelques points de peau percent à travers la base. Les rangées ont besoin de véritables séparations. Le 17 concentre les tresses au sommet. Le 18 manque d’une séparation nette entre ses deux brins. Les mèches du 19 restent tubulaires et changent de position en version légère. Sur le 20, le nœud manque de souplesse.",
        ),
    ]
    html = """<!doctype html><html lang="fr"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
 <title>PLEIN AXE · Inspection de la palette</title>
 <style>
 *{box-sizing:border-box} body{margin:0 auto;padding:clamp(16px,4vw,48px);background:#091719;color:#e8f2f3;font:17px/1.53 system-ui;max-width:1460px}
 header{font-size:.84rem;letter-spacing:.1em;text-transform:uppercase;font-weight:700;color:#77e9be}
 h1,h2,h3{line-height:1.14;letter-spacing:-.03em}h1{font-size:clamp(2rem,4.4vw,4.5rem);margin:.5em 0}
 h2{border-top:1px solid #365759;padding-top:1.1em;margin-top:1.8em;font-size:clamp(1.7rem,3vw,2.4rem)}
 h3{margin:1.4em 0 .4em;font-size:1.4rem}p{max-width:82ch;color:#c0d3d5}a{color:#7aebc2;text-underline-offset:.2em}
 nav{display:flex;flex-wrap:wrap;gap:.5em 1.4em}figure{padding:0;margin:1.1em 0}img{display:block;width:100%;height:auto}
 figcaption{color:#adc3c5;font-size:.95rem;margin-top:.4em}.pair{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:1em}
 details summary{color:#86e6c6;cursor:pointer} @media(max-width:850px){.pair{display:block}}
 </style>
 <header>Plein Axe &nbsp; / &nbsp; Laboratoire local &nbsp; / &nbsp; Rendus hors Studio</header>
 <h1>La palette de coiffures</h1>
 <p>Les 20 coupes en deux niveaux de détail, les 6 exemples GLB et les 10 OBJ sont présentés sur la même tête neutre AXE-01. Clique sur une planche pour l’examiner en grand. Les essais ci-dessous mesurent les maillages fournis et une reconstruction de contrôle indépendante du moteur de jeu.</p>
 <nav><a href="#courbes">Tresses libres</a><a href="#plaquees">Plaquées</a><a href="#palette">20 coupes</a>
 <a href="#exemples">Exemples</a><a href="#obj">MakeHuman</a><a href="mesures.csv">56 mesures CSV</a><a href="ancrages.json">Ancrages JSON</a></nav>
 <h2 id="courbes">17 &nbsp; / &nbsp; Longueur libre des tresses</h2>
 <p>L’essai conserve 32 racines de huit sections à huit sommets. Ces 2 048 points gardent leurs coordonnées et leurs couleurs à toutes les longueurs. Chaque retombée suit une trajectoire unique, taillée à 38, 100 et 152 % de sa longueur de référence. Le pas de la torsion dépend de la distance parcourue. Les mèches intérieures s’ouvrent vers les tempes pour dégager les yeux.</p>"""
    html += image(
        "17_Longueurs_corrigees",
        "Essai sur courbes. Écart de longueur inférieur à un millionième de la référence sur les 32 tresses.",
    )
    html += """<p>Dans les GLB d’origine, les racines restent fixes, mais le dernier anneau d’attache se déplace de 0,000975 unité au maximum. La longueur libre s’écarte de la demande de 2,45 points au plus. À 152 %, une mèche passe devant l’œil.</p>"""
    html += image(
        "17_Tresses_du_pack",
        "Fichiers GLB du pack. Les vues avant et arrière utilisent le même cadrage que dans l’essai sur courbes.",
    )
    html += """<h2 id="plaquees">16 &nbsp; / &nbsp; Plaquées sans retombée</h2>
 <p>Avec le générateur du pack, régler la longueur libre à 0 % déplace certains sommets plaqués de 0,04183 unité. La nouvelle terminaison conserve les 3 648 sommets des huit rangées et ferme directement la dernière section à la nuque. Le nombre de rangées correspond au réglage par défaut du pack.</p>"""
    html += image(
        "16_Tresses_plaquees",
        "Le troisième exemple coupe la longueur libre à zéro et garde le relief de toute la partie attachée.",
    )
    html += """<h2 id="palette">Les 20 bases réglables</h2>
 <p>Chaque fichier GLB contient un maillage sans transformation supplémentaire. Le haut suit l’axe Y et l’avant le sens positif de Z. L’origine reprend le repère du crâne AXE-01, près du niveau des yeux. Les coordonnées sont dans les unités du modèle. La conversion de COLOR_0 du RVB linéaire au sRGB précède l’éclairage de contrôle.</p>
 <p>Le tableau de mesures contient les limites des volumes, les couleurs des sommets et les triangles après triangulation. Aucun des 56 maillages inspectés ne comporte de triangle d’aire nulle. Ce contrôle laisse ouverts les risques de traversée du crâne, de scintillement et d’intersection en mouvement.</p>"""
    for interval, label, note in sheet_pairs:
        html += f"<h3>{interval} &nbsp; / &nbsp; {label}</h3><p>{note}</p><div class='pair'>"
        html += (
            image("Detail_" + interval, "Détail " + interval)
            + image("Leger_" + interval, "Léger " + interval)
            + "</div>"
        )
    html += """<h2 id="exemples">Les six exemples fournis</h2>
 <p>Sur le crâne neutre, J1193405 montre de petits jours au sommet. Chez J1390649, la démarcation des pointes est trop uniforme et une mèche couvre un œil. J411975 a des mèches proches des sourcils et des oreilles. La frange de J648779 descend comme les dents d’un peigne. Ces observations concernent les fichiers du pack avant adaptation au joueur.</p>"""
    html += image(
        "Exemples_01-05", "Les quatre exemples personnalisés et la tresse à 152 %."
    ) + image("Exemples_06-06", "La tresse à 38 % sous les mêmes six angles.")
    html += """<h2 id="obj">Les dix modèles MakeHuman</h2>
 <p>Les positions OBJ d’origine ne partagent pas le pivot des GLB. Les fichiers .mhclo fournissent les appuis sur le maillage de référence et les corrections d’échelle. Le rendu utilise les textures RGBA avec un seuil d’opacité fixe de 40 %. Ce test statique ne prédit pas le tri des transparences sous Roblox.</p>
 <p>Afro01 possède des fibres fines mais des tempes très denses. Bob01, bob02 et short03 font tomber la frange devant le visage. Braid01 présente une grande tresse unique. Long01 garde un effet de nappe. Ponytail01 donne une bonne indication de la direction des cheveux tirés. Short01 aide à étudier les fibres fines, short02 présente une lisière franche et short04 une nuque en V.</p><div class='pair'>"""
    html += (
        image("MakeHuman_01-05", "Cinq premières coupes. Cadrage serré sur la tête.")
        + image("MakeHuman_06-10", "Cinq dernières coupes. Cadrage serré sur la tête.")
        + "</div>"
    )
    html += image(
        "MakeHuman_Longueurs",
        "Plan large pour voir les pointes des trois coiffures les plus longues.",
    )
    html += """<p>Sources locales uniquement. Les GLB proviennent de la palette fournie. Les dix OBJ MakeHuman indiquent CC0. Les images montrent des essais techniques sur une tête neutre, hors du jeu. Les comparatifs des joueurs en situation de match et les mesures de performances sont à contrôler séparément dans Studio.</p><a href="#">Retour au début</a></html>"""
    (OUT / "Inspection.html").write_text(html, encoding="utf-8")


if __name__ == "__main__":
    lengths()
    meta = summary()
    assert len(meta) == 56 and all(row[4] == 0 for row in meta)
    report()
