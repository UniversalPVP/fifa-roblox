"""Check both offline galleries against the index, roster, local files and raw renders."""

import argparse
import csv
import hashlib
import json
import re
from collections import Counter
from pathlib import Path
from urllib.parse import unquote
from urllib.request import url2pathname

import numpy as np
from calibrate import measurements, read, work
from compare_catalogue import crop, directory, retakes
from PIL import Image


def payload(path):
    data = path.read_text(encoding="utf-8")
    if len(re.findall(r'<script type="application/json" id="data">', data)) != 1:
        raise ValueError(path)
    return json.loads(
        data.split('<script type="application/json" id="data">', 1)[1].split(
            "</script>", 1
        )[0]
    )


def digest(image):
    return hashlib.sha256(image.tobytes()).digest()


def verify(root):
    ids, _ = measurements("final")
    shots = read("photo_audit.json")
    cards = directory()
    details = read("closeups.json") if (work / "closeups.json").exists() else []
    index = {uid: i for i, uid in enumerate(details)}
    replacements = retakes(ids, details)
    local = payload(work / "Comparatif-local.html")
    share = payload(root / "Comparatif.html")
    assert share["root"] == "" and local["root"].startswith("file:")
    assert not re.search(
        r"file:|/Users/|\\Users\\|\.jpeg|[\\/]Images[\\/]",
        json.dumps(share),
        re.IGNORECASE,
    )
    with (root / "Controle.csv").open("r", encoding="utf-8-sig", newline="") as src:
        csv_rows = list(csv.reader(src, delimiter=";"))[1:]
    assert (
        ids
        == sorted(cards)
        == [r["id"] for r in share["rows"]]
        == [r["id"] for r in local["rows"]]
        == [r[0] for r in csv_rows]
    )
    counters = Counter()
    fingerprints = set()
    files = {}
    for i, uid in enumerate(ids):
        a, b = local["rows"][i], share["rows"][i]
        assert a["id"] == uid and a.keys() - b.keys() == {
            "photos",
            "metrics",
            "reference",
        }
        assert all(a[k] == v for k, v in b.items())
        assert len(a["metrics"]) == (13 if shots[uid]["metrics"] else 0)
        assert len(a["near"]) == 3 and uid not in a["near"]
        actual = {Path(url2pathname(path[7:])).resolve() for path, _ in a["photos"]}
        assert len(actual) == len(shots[uid]["photos"]) and all(
            p.is_file() for p in actual
        )
        assert {p.name for p in actual} == {
            Path(p["path"]).name for p in shots[uid]["photos"]
        }
        counters["localPhotos"] += len(actual)
        for side, field in enumerate(["face", "profile"]):
            assert b[field] == crop(i, side, index.get(uid), replacements.get(uid))
            if field == "face":
                assert csv_rows[i][6] == b[field][0]
                slot = index[uid] % 4 if uid in index else replacements.get(uid, i) % 20
                assert csv_rows[i][7] == str(1 + slot)
            if uid in replacements:
                assert b[("beforeFace", "beforeProfile")[side]] == crop(i, side)
            file, x, y, w, h, sw, sh = b[field]
            assert sw == 1920 and sh == 852
            files.setdefault(unquote(file), []).append((x, y, w, h, uid, field))
    for file, items in files.items():
        path = (root / file).resolve()
        assert path.is_relative_to(root.resolve())
        with Image.open(path) as im:
            assert im.mode == "RGB" and im.size == (1920, 852)
            rgb = np.asarray(im)
        for x, y, w, h, uid, field in items:
            tile = rgb[y : y + h, x : x + w]
            roi = tile[int(h * 0.33) : int(h * 0.84), int(w * 0.34) : int(w * 0.66)]
            key = digest(roi)
            assert key not in fingerprints, (uid, field, "duplicate crop")
            assert np.std(roi.mean(axis=-1)) > 4, (uid, field, "blank")
            # A failed face colour map can leave the ears, eyes and lips
            # intact on a black shell. Sample the neck away from the chin.
            centre = 0.50 if field == "face" else 0.45
            neck = tile[
                int(h * 0.845) : int(h * 0.905),
                int(w * (centre - 0.035)) : int(w * (centre + 0.035)),
            ]
            r, _, b = np.median(neck, axis=(0, 1))
            assert r >= 42 or r - b >= 8, (uid, field, "black surface")
            fingerprints.add(key)
            counters[field] += 1
    assert counters == {"localPhotos": 4056, "face": 3967, "profile": 3967}
    print(
        json.dumps(
            {
                **counters,
                "unique": len(fingerprints),
                "detailPlayers": len(details),
                "files": len(files),
            }
        )
    )


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("root", nargs="?", type=Path, default=work / "Envoi")
    verify(cli.parse_args().root)
