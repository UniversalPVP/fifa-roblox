"""Download only explicitly CC0 components and verify the exact files used by AXE-01."""

import hashlib
import json
from pathlib import Path
from urllib.request import urlopen
from zipfile import ZipFile

ROOT = "https://raw.githubusercontent.com/makehumancommunity/mpfb2/30c159e4632ce72a6c0c6ec9650987cf432608cc/"
PACK = "https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip"
dest = Path("build/QA276")
dest.mkdir(parents=True, exist_ok=True)
manifest = json.loads(Path(__file__).with_name("sources.json").read_text())
for name, (source, digest) in manifest.items():
    path = dest / name
    if path.exists():
        data = path.read_bytes()
    elif source.startswith("skins/"):
        arc = dest / "core.zip"
        if not arc.exists():
            with urlopen(PACK, timeout=120) as response:
                arc.write_bytes(response.read())
        with ZipFile(arc) as pack:
            data = pack.read(source)
    else:
        with urlopen(ROOT + source, timeout=40) as response:
            data = response.read()
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError(f"Source modifiée, import refusé : {name}")
    if not path.exists():
        path.write_bytes(data)
print(len(manifest), "sources vérifiées")
