"""Package verified Studio captures. Run from the project root after bilan274.py.

Private comparisons link local photographs. The ZIP only contains the anonymous
viewer, Studio renders and three rotations without hardware metadata.
"""
import json
from pathlib import Path
from zipfile import ZIP_STORED, ZipFile

import cv2 as cv
import numpy as np

from coiffures273 import ORDER, PAGES, sheet
from galerie274 import ROOT, gallery
from livraison272 import check, safe_video


def baseline():
    for i in range(1, 167):
        path = (Path("build/QA273/Lots") / f"{PAGES.index(i)+1:03}.jpg" if i in PAGES
                else Path("build/QA272/Apres") / f"{i:03}.jpg")
        image, rows = sheet(path, ORDER[(i-1)*24:i*24])
        target = ROOT / "EffectifsAvant" / f"{i:03}.jpg"
        target.parent.mkdir(exist_ok=True)
        if target.exists():
            check(image == target.read_bytes(), str(target))
        else:
            target.write_bytes(image)
        target.with_suffix(".json").write_text(json.dumps(rows), encoding="utf-8")
    (ROOT / "Comparatifs.html").write_text(gallery(True), encoding="utf-8")


def verify_motion(path):
    reader = cv.VideoCapture(str(path))
    try:
        fps = reader.get(cv.CAP_PROP_FPS)
        expected = int(reader.get(cv.CAP_PROP_FRAME_COUNT))
        check(reader.isOpened() and fps > 0 and expected / fps >= 11.9, str(path))
        frames = 0
        samples = []
        while reader.grab():
            if frames % max(1, round(fps*.5)) == 0:
                ok, img = reader.retrieve()
                check(ok and img.shape[1] >= 1000 and img.shape[0] >= 500, str(path))
                samples.append(cv.resize(img, (192, 96), interpolation=cv.INTER_AREA))
            frames += 1
        check(frames == expected, str(path))
        # Verify movement independently in each of the six cells.
        changes = np.abs(np.diff(np.array(samples, dtype=np.int16), axis=0))
        motion = changes.reshape(len(samples)-1, 2, 48, 3, 64, 3).mean(axis=(2, 4, 5))
        check(np.all(np.median(motion, axis=0) > 1.), "Rotation figée " + str(path))
        print(path.name, frames, "images", round(frames / fps, 2), "s")
    finally:
        reader.release()


def deliver():
    baseline()
    checked = json.loads((ROOT / "Volumes/controle.json").read_bytes())
    check(not checked["erreurs"] and checked["portraits"] == len(ORDER), "Bilan incomplet")
    selected = json.loads((ROOT / "extrait.json").read_bytes())
    viewer = gallery(False)
    check(not any(marker in viewer for marker in ("file:/", ":\\", "/Users/", *ORDER)), "Données privées")
    payload = {"A-LIRE.html": viewer.encode("utf-8")}
    stats = {}
    close = {}
    for folder, sequence, step in (("Avant", selected, 3), ("Apres", selected, 3),
                                   ("EffectifsAvant", ORDER, 24), ("Effectifs", ORDER, 24)):
        for start in range(0, len(sequence), step):
            name = f"{folder}/{start//step+1:03}.jpg"
            payload[name], rows = sheet(ROOT/name, sequence[start:start+step])
            for row in rows:
                if folder in ("Avant", "Apres"):
                    close[folder, row[0]] = row
                else:
                    stats[folder, row[0]] = row
    for uid in selected:
        for folder, group in (("Apres","Effectifs"), ("Avant","EffectifsAvant")):
            check(close[folder, uid] == stats[group, uid], "Gros plan discordant " + uid)
    before = [stats["EffectifsAvant", uid] for uid in ORDER]
    after = [stats["Effectifs", uid] for uid in ORDER]
    print("Géométrie cheveux et fibres, triangles proches avant et après",
          sum(r[4]+r[5] for r in before), sum(r[4]+r[5] for r in after))
    print("Pic proche", max((r[4]+r[5], r[0]) for r in after),
          "pic tête distante", max((r[6], r[0]) for r in after))
    for i in range(1, 4):
        label = f"Rotation{i}.mp4"
        clip, seconds = safe_video((ROOT / label).read_bytes())
        check(seconds >= 12, label)
        payload["Videos/" + label] = clip
    check(len(payload) == 372, "Médias manquants")
    folder = ROOT/"Envoi"
    archive = ROOT/"Envoi.zip"
    for name, raw in payload.items():
        dest = folder / name
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(raw)
        if name.endswith(".mp4"):
            verify_motion(dest)
    check({f.relative_to(folder).as_posix() for f in folder.rglob("*") if f.is_file()} == set(payload),
          "Fichier supplémentaire")
    with ZipFile(archive, "w", ZIP_STORED) as out:
        for name in sorted(payload):
            out.write(folder/name, name)
    with ZipFile(archive) as src:
        check(sorted(src.namelist()) == sorted(payload) and src.testzip() is None, "Archive invalide")
        for name, raw in payload.items():
            check(src.read(name) == raw, name)
    print("Archive vérifiée", len(payload), "fichiers", archive.stat().st_size, "octets")


if __name__ == "__main__":
    deliver()
