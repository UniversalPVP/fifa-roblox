"""Analyse local photos without changing them. The diagnostic files stay private."""

import csv
import hashlib
import json
import math
import os
import re
import sys
from pathlib import Path

import cv2 as cv
import mediapipe as mp
import numpy as np

base = Path(
    os.environ.get(
        "PA_SOURCE", Path.home() / "Downloads/PLEIN-AXE-Photos-Joueurs-3D/PLEIN-AXE"
    )
).resolve()
dest = Path("build/Atelier250")
people = json.loads((base / "Joueurs.json").read_text(encoding="utf-8-sig"))


def rows(name):
    with (base / name).open(encoding="utf-8-sig") as src:
        return list(csv.DictReader(src, delimiter=";"))


inventory = {r["Chemin local"]: r for r in rows("Inventaire.csv")}
assert {k for k, v in people.items() if not v["photos"]} == {
    r["Identifiant"] for r in rows("Sans-photo.csv")
}
v = mp.tasks.vision
cv.setNumThreads(1)


def model(path):
    return mp.tasks.BaseOptions(model_asset_buffer=(dest / path).read_bytes())


face = v.FaceLandmarker.create_from_options(
    v.FaceLandmarkerOptions(
        base_options=model("face.task"),
        num_faces=4,
        min_face_detection_confidence=0.33,
        min_face_presence_confidence=0.42,
    )
)
seg = v.ImageSegmenter.create_from_options(
    v.ImageSegmenterOptions(
        base_options=model("segment.tflite"),
        output_category_mask=True,
        output_confidence_masks=False,
    )
)


def arr(a):
    return np.round(a.astype(float), 5).tolist()


def short(v):
    return round(float(v), 5)


def read(image):
    return mp.Image(image_format=mp.ImageFormat.SRGB, data=np.ascontiguousarray(image))


def mask_data(im):
    return seg.segment(read(im)).category_mask.numpy_view().squeeze().copy()


def extract(uid, p, *, surface=False, hair_mask=False):
    rel = p["fichier"]
    f = (base / rel).resolve()
    assert f.is_relative_to(base)
    buf = f.read_bytes()
    item = inventory[rel]
    assert (
        item["Identifiant"] == uid
        and hashlib.sha256(buf).hexdigest() == p["sha256"] == item["SHA-256"]
    )
    bgr = cv.imdecode(np.frombuffer(buf, np.uint8), cv.IMREAD_COLOR)
    if bgr is None:
        from PIL import Image

        with Image.open(f) as decoded:
            bgr = cv.cvtColor(np.array(decoded.convert("RGB")), cv.COLOR_RGB2BGR)
    h, w = bgr.shape[:2]
    r = {
        "path": rel,
        "source": item["Page de provenance"],
        "date": item["Prise de vue"],
        "tag": p["vue"],
        "size": [w, h],
        "dimensions": (w, h) == (p["largeur"], p["hauteur"]),
    }
    s = min(1.0, 1200 / max(w, h))
    im = cv.cvtColor(
        cv.resize(bgr, None, fx=s, fy=s, interpolation=cv.INTER_AREA), cv.COLOR_BGR2RGB
    )
    h, w = im.shape[:2]
    faces = face.detect(read(im)).face_landmarks
    r["faces"] = len(faces)
    # Tiny heads in landscape photographs can be lost when the full frame is reduced.
    if not faces and w >= 600 and h >= 420 and "dos" not in p["vue"].lower():
        spans = []
        for x in [0, w // 3]:
            for y in [0, h // 3]:
                piece = im[y : y + 2 * h // 3, x : x + 2 * w // 3]
                for points in face.detect(read(piece)).face_landmarks:
                    for a in points:
                        a.x = (a.x * piece.shape[1] + x) / w
                        a.y = (a.y * piece.shape[0] + y) / h
                        a.z *= piece.shape[1] / w
                    if not any(
                        abs(a[1].x - points[1].x) < 0.05
                        and abs(a[1].y - points[1].y) < 0.05
                        for a in spans
                    ):
                        spans.append(points)
        faces = spans
        r["faces"] = len(faces)
    if len(faces) != 1:
        m = mask_data(im)
        r["coverage"] = arr(np.bincount(m.ravel(), minlength=6) / m.size)
        r["review"] = (
            "plusieurs personnes"
            if faces
            else "silhouette seule ou visage inexploitable"
        )
        return r
    a = np.array([[p.x * w, p.y * h, p.z * w] for p in faces[0]])

    def unit(x):
        return x / max(1e-6, np.linalg.norm(x))

    x = unit(a[263] - a[33])
    z = unit(np.cross(x, a[152] - a[10]))
    y = unit(np.cross(z, x))
    pts = (a - a[168]) @ np.stack([x, y, z], axis=1)

    def dx(l, r):
        return abs(pts[l, 0] - pts[r, 0])

    def dy(l, r):
        return abs(pts[l, 1] - pts[r, 1])

    fw = dx(234, 454)
    fh = dy(10, 152)
    if fw < 15 or fh < 14:
        return r
    yaw = abs(math.degrees(math.asin(min(1.0, abs(x[2])))))
    pitch = abs(math.degrees(math.asin(min(1.0, abs(y[2])))))
    r.update(
        yaw=short(yaw),
        pitch=short(pitch),
        width=short(fw),
        angle="profil" if yaw > 58 else "trois-quarts" if yaw > 23 else "face",
    )
    if surface:
        # Keep landmarks in memory only. Use dimensions relative to the skull
        # and a local frame independent of the camera's roll and yaw.
        r["surface"] = pts / fw
        return r
    # Areas are in normalised anatomical coordinates, not fixed pixel offsets.
    box = np.float32(
        [
            a[168, :2] + x[:2] * fw * i + y[:2] * fw * j
            for i, j in [(-1, -1.1), (1, -1.1), (-1, 1.25)]
        ]
    )
    warp = cv.getAffineTransform(box, np.float32([[0, 0], [256, 0], [0, 300]]))
    crop = cv.warpAffine(
        im, warp, (256, 300), borderMode=cv.BORDER_CONSTANT, borderValue=(232, 232, 232)
    )
    mask = mask_data(crop)
    if hair_mask:
        return mask
    hair = mask == 1
    gray = cv.cvtColor(crop, cv.COLOR_RGB2GRAY).astype(float)

    def patch(i, rad):
        xx, yy = np.rint(warp @ np.r_[a[i, :2], 1]).astype(int)
        return crop[
            max(0, yy - rad) : yy + rad + 1, max(0, xx - rad) : xx + rad + 1
        ].reshape(-1, 3)

    def median(ids, rad):
        b = np.concatenate([patch(i, rad) for i in ids])
        return np.median(b, axis=0) if b.size else np.array([0, 0, 0])

    skin = median([50, 280, 101, 330, 151, 108, 337], 4)
    beard = median([175, 172, 397, 136, 365, 148, 377], 4)
    lip = median([164, 185, 409], 2)
    brow = median([105, 334, 66, 296], 2)
    pupils = median([468, 473], 2)
    hair_rgb = np.median(crop[hair], axis=0) if hair.sum() > 50 else brow
    texture = cv.Laplacian(gray, cv.CV_64F)
    erode = cv.erode(hair.astype(np.uint8), np.ones((4, 4), np.uint8)) > 0
    cols = np.where(hair.any(axis=0))[0]
    curve = np.where(hair.any(axis=0), hair.argmax(axis=0), 300)
    crown = curve[75:181]
    # At eye level the temples and collar are separate from the top outline.
    neck = mask[215:253, 82:174] == 2
    body = (mask[244:288] == 4) | (mask[244:288] == 2)
    shoulder = np.percentile(np.sum(body, axis=1), 85)
    r["look"] = {
        "skin": arr(skin),
        "hair": arr(hair_rgb),
        "brow": arr(brow),
        "eye": arr(pupils),
        "beard": short((skin.mean() - beard.mean()) / max(1, skin.mean())),
        "mustache": short((skin.mean() - lip.mean()) / max(1, skin.mean())),
        "coverage": int(hair.sum()),
        "side": int(hair[136:, :].sum()),
        "wide": int(np.ptp(cols)) if cols.size else 0,
        "texture": short(np.mean(np.abs(texture[erode]))) if erode.any() else 0,
        "part": short(
            (hair[:135, :128].sum() * 1.0 - hair[:135, 128:].sum()) / max(1, hair.sum())
        ),
        "crown": arr(np.percentile(crown, [5, 50, 95])),
        "neck": short(neck.sum(axis=1).max()),
        "shoulder": short(shoulder),
    }
    r["geo"] = {
        k: short(t)
        for k, t in {
            "skull": fw / fh,
            "heightHead": fh / dx(127, 356),
            "forehead": dx(103, 332) / fw,
            "browHeight": dy(10, 9) / fh,
            "eyeSize": (dx(33, 133) + dx(362, 263)) / fw,
            "spacing": dx(468, 473) / fw,
            "opening": (dy(159, 145) + dy(386, 374)) / fw,
            "tilt": (pts[133, 1] + pts[362, 1] - pts[33, 1] - pts[263, 1]) / fw,
            "nose": dx(98, 327) / fw,
            "bridge": (pts[168, 2] - pts[4, 2]) / fw,
            "tip": dy(168, 4) / fh,
            "ear": dx(127, 356) / fw,
            "earTilt": dx(93, 323) / fw,
            "jaw": dx(172, 397) / fw,
            "chin": dy(17, 152) / fh,
            "cheek": dx(50, 280) / fw,
            "mouth": dx(61, 291) / fw,
            "lips": (dy(0, 13) + dy(14, 17)) / fh,
            "arch": (dy(105, 159) + dy(334, 386)) / fw,
            "brows": (dy(105, 52) + dy(334, 282)) / fw,
            "orbit": (pts[33, 2] - pts[168, 2]) / fw,
            "slope": (pts[10, 2] - pts[9, 2]) / fw,
            "asym": (pts[61, 1] - pts[291, 1]) / fw,
            "jawline": dx(136, 365) / fw,
            "temple": dx(162, 389) / fw,
            "neck": r["look"]["neck"] / 128,
        }.items()
    }
    r["quality"] = short(
        min(1, fw / 128) * max(0.05, 1 - yaw / 68) * max(0.15, 1 - pitch / 65)
    )
    return r


if __name__ == "__main__":
    pilot = ["J17965", "J342229", "J1281422", "J370846", "J707447", "S047-23"]
    order = pilot + [k for k in people if k not in pilot]
    path = dest / "readings"
    path.mkdir(exist_ok=True)
    for j, uid in enumerate(order):
        if len(sys.argv) == 3 and not int(sys.argv[1]) <= j < int(sys.argv[2]):
            continue
        assert re.fullmatch(r"[A-Za-z0-9-]+", uid)
        dst = path / (uid + ".json")
        if dst.exists() and [
            (r["path"], r.get("sha256"))
            for r in json.loads(dst.read_text(encoding="utf-8"))
        ] == [(p["fichier"], p["sha256"]) for p in people[uid]["photos"]]:
            continue
        report = [extract(uid, p) for p in people[uid]["photos"]]
        for r, p in zip(report, people[uid]["photos"]):
            r["sha256"] = p["sha256"]
        dst.write_text(json.dumps(report, ensure_ascii=False), encoding="utf-8")
        if j < 6 or j % 100 == 99:
            print(j + 1, uid, len(report), sum("geo" in r for r in report))
        if "--pilot" in sys.argv and j == 5:
            break
