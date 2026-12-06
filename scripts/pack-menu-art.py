"""Pack the local menu illustration for Roblox Studio. Requires Pillow and zstandard."""

from base64 import b64encode
from pathlib import Path
from textwrap import wrap

from PIL import Image, ImageOps
from zstandard import ZstdCompressor


root = Path(__file__).resolve().parents[1]
source = root / "assets" / "match-rapide.png"
output = root / "src" / "client" / "MatchArtworkPixels.luau"
size = (720, 522)

with Image.open(source) as image:
    cropped = ImageOps.fit(image.convert("RGB"), size, Image.Resampling.LANCZOS)

# Quantize the channels to 5/6/5 bits. The smooth gradients retain the extra green bit.
pixels = bytearray(size[0] * size[1] * 2)
for index, (red, green, blue) in enumerate(cropped.get_flattened_data()):
    color = (round(red * 31 / 255) << 11) | (round(green * 63 / 255) << 5) | round(blue * 31 / 255)
    pixels[2 * index] = color & 255
    pixels[2 * index + 1] = color >> 8

encoded = b64encode(ZstdCompressor(level=16).compress(pixels)).decode("ascii")
lines = "\n".join(f'\t\t"{line}",' for line in wrap(encoded, 112))
output.write_text(
    "-- Generated from assets/match-rapide.png by scripts/pack-menu-art.py.\n"
    f"return {{\n\twidth = {size[0]},\n\theight = {size[1]},\n\tchunks = {{\n{lines}\n\t}},\n}}\n",
    encoding="utf-8",
    newline="\n",
)
