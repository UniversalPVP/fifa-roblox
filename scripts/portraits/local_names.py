"""Private roster display names. Run from repository root with the user's local index.
The optional module belongs to local Studio builds only. Do not copy it to src.
"""

import json
import os
import re
import unicodedata
from pathlib import Path

ROOT = Path("build/QA262")
SOURCE = Path(
    os.environ.get(
        "PA_SOURCE", Path.home() / "Downloads/PLEIN-AXE-Photos-Joueurs-3D/PLEIN-AXE"
    )
)
PAIRS = (
    "iy",
    "ie",
    "ea",
    "ou",
    "oa",
    "ui",
    "ai",
    "ck",
    "sz",
    "bp",
    "dt",
    "fv",
    "mn",
    "gj",
    "lr",
    "vy",
    "kc",
    "hg",
    "zs",
    "xk",
    "wz",
    "qc",
)


def fold(name):
    return "".join(
        a for a in unicodedata.normalize("NFKD", name.casefold()) if a.isalpha()
    )


def variants(name):
    # Preserve the onset and rhythm of the family name. Avoid introducing
    # a silent separator or just changing accents and capitalisation.
    start = name.rfind(" ") + 1
    for i in range(start + 1, len(name)):
        if name[i] == name[i - 1] and name[i].isalpha() and len(name) - start >= 5:
            yield name[:i] + name[i + 1 :]
    order = list(range(start + 1, len(name)))
    preferred = [
        i
        for i in order
        if fold(name[i]) in "aeiouy" and not unicodedata.combining(name[i])
    ]
    order = preferred[::-1] + order[::-1] + [start]
    for i in dict.fromkeys(order):
        base = fold(name[i])
        if len(base) != 1:
            continue
        for pair in PAIRS:
            if base not in pair:
                continue
            letter = pair.replace(base, "")
            if letter in {fold(name[i - 1 : i]), fold(name[i + 1 : i + 2])}:
                continue
            if name[i].isupper():
                letter = letter.upper()
            yield name[:i] + letter + name[i + 1 :]
    for i in range(len(name) - 1, -1, -1):
        if name[i].isalpha():
            for new in "aeionr":
                yield (
                    name[:i]
                    + (new.upper() if name[i].isupper() else new)
                    + name[i + 1 :]
                )


def generate():
    data = json.loads((SOURCE / "Joueurs.json").read_text("utf-8-sig"))
    slots = {
        ln.split("|")[0]
        for ln in Path("tests/Directory.luau").read_text("utf8").splitlines()
        if ln.count("|") == 5
    }
    assert set(data) <= slots
    originals = {
        fold(row[k])
        for row in data.values()
        for k in ("nom", "nom_complet")
        if row.get(k)
    }
    used = set(originals)
    aliases = {}
    for uid in sorted(data):
        name = unicodedata.normalize("NFC", data[uid]["nom"].strip())
        assert re.fullmatch(r"[A-Z0-9-]+", uid)
        alias = next(x for x in variants(name) if fold(x) not in used)
        if len(name) == len(alias):
            assert sum(a != b for a, b in zip(name, alias, strict=True)) == 1
        else:
            assert any(name[:i] + name[i + 1 :] == alias for i in range(len(name)))
        assert not any(c in alias for c in '<>\n\r|;"\\') and alias[0] not in "+-=@"
        used.add(fold(alias))
        aliases[uid] = alias
    assert len(used) - len(originals) == len(data)
    ROOT.mkdir(exist_ok=True, parents=True)
    (ROOT / "aliases.json").write_text(
        json.dumps(aliases, ensure_ascii=False), encoding="utf8"
    )
    (ROOT / "LocalNames.luau").write_text(
        "-- Private Studio preview only.\nreturn table.freeze({\n"
        + "".join(f'\t["{uid}"] = "{val}",\n' for uid, val in aliases.items())
        + "})\n",
        encoding="utf8",
    )
    print(
        len(aliases),
        "unique one-letter variants,",
        aliases.get("J342229"),
        aliases.get("J418560"),
    )
    # Reuse the two canonical Rojo projects. Do not include references or
    # aliases in the standard project, even in replicated storage.
    for key, source in (
        ("Game", "default.project.json"),
        ("Gallery", "tests/portraits.project.json"),
    ):
        path = Path(source)
        project = json.loads(path.read_text(encoding="utf-8"))

        def relative(node, base=path.parent):
            for k, v in node.items():
                if k == "$path":
                    node[k] = Path(os.path.relpath(base / v, ROOT)).as_posix()
                elif isinstance(v, dict):
                    relative(v)

        relative(project)
        project["tree"]["ReplicatedStorage"]["PleinAxe"]["LocalNames"] = {
            "$path": "LocalNames.luau"
        }
        (ROOT / (key + ".project.json")).write_text(
            json.dumps(project, indent=2, ensure_ascii=False), encoding="utf8"
        )


if __name__ == "__main__":
    generate()
