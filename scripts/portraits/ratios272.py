"""Use fit271 on exactly the SHA-checked frontal photos selected by skin272.

Run with the same Python environment as skin272. No uploads, generated
images or face embeddings. The cache stores proportional lengths only.
"""
import hashlib
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps
from fit271 import marks, load

OUT = Path("build/QA272/Formes")


def collect():
    OUT.mkdir(exist_ok=True, parents=True)
    photos = load(OUT.parent / "Peau/portraits.json")
    roster = load(Path("build/QA269/Inventaire.json"))
    with (OUT/"photos.jsonl").open("w",encoding="utf-8") as file:
        for uid, entry in photos.items():
            if not entry.get("traits"):
                continue
            sig = entry["traitPhoto"]
            ref = next(x for x in roster[uid]["photoDetails"] if x["sha256"] == sig and x["id"] == uid)
            path = Path(ref["path"])
            assert path.name.startswith(uid + "_") and hashlib.sha256(path.read_bytes()).hexdigest() == sig
            with Image.open(path) as raw:
                im = ImageOps.exif_transpose(raw)
                im.thumbnail((1300,1300))
                result = marks(np.asarray(im.convert("RGB")))
            if not result:
                continue
            # A second detection must agree with the first independent pass.
            if any(abs(100*result[k]-v) > .10 for k,v in entry["traits"].items() if k in result):
                continue
            file.write(json.dumps(dict(uid=uid, sha=sig, ratios=result), allow_nan=False)+"\n")


if __name__ == "__main__":
    collect()
