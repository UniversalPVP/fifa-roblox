"""Package the Blender exports into an isolated Studio place. Never overwrite the game project."""

import base64
import json
import shutil
import subprocess
from pathlib import Path

from atlas import bake
from PIL import Image

q = Path("build/QA276")
src = Path(__file__).parent
out = q / "Proto" / "Data"
assert (out / "Skin0.luau").is_file(), "Exécuter sculpt.py d'abord"
tex = Image.open(q / "young_lightskinned_male_diffuse2.png").convert("RGB")
assert tex.size == (2048, 2048)
raw = bake(tex, out / "Skin0.luau")
for i in range(16):
    data = base64.b64encode(raw[i * 98304 : (i + 1) * 98304]).decode("ascii")
    (out / f"Tex{i + 1:02}.luau").write_text('return "' + data + '"\n')
for name in ["init.luau", "Load.client.luau"]:
    shutil.copyfile(src / name, (q / "Proto" if name == "init.luau" else q) / name)
project = json.loads(Path("default.project.json").read_text().replace('"src/', '"../../src/'))
project["tree"]["ReplicatedStorage"]["PortraitLab"] = {"$path": "Proto"}
project["tree"]["StarterPlayer"]["StarterPlayerScripts"]["PortraitTest"] = {
    "$path": "Load.client.luau"
}
(q / "Studio.project.json").write_text(json.dumps(project))
subprocess.run(["rojo", "build", q / "Studio.project.json", "-o", q / "Test.rbxl"], check=True)
