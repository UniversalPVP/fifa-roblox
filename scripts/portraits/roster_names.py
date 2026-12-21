"""Build the display-only roster from a local player index. Python 3.10+.

Pass --source /path/to/Joueurs.json if needed. No pictures, URLs, full names
or other data from the private index are copied into the generated module.
"""
import argparse
import hashlib
import json
import re
import unicodedata
from pathlib import Path

from reserves279.generate import DEFAULT, SHARED, roster

OUT = SHARED / "RosterNames.luau"
# Selected display spellings, indexed by portrait. Distribute the same edit
# to namesakes (e.g. siblings) unless it would merge two distinct records.
CHOICES = {
    "J315253": "Langa",
    "J181778": "Emersom",
    "J807165": "Meïdé",
    "J361914": "Aguert",
    "J370846": "Weal",
    "J167799": "Højbjerk",
    "J653610": "Payxão",
    "J127189": "Kondogvia",
    "J392770": "Gomez",
    "J418659": "Gouiry",
    "J1183719": "Abdellah",
    "J743515": "Rissel",
    "J344152": "Édouart",
    "J184892": "Thauven",
    "J318523": "Perraut",
    "J84301": "Antré",
    "J82442": "Girout",
    "J318470": "Safonof",
    "J616341": "Mendez",
    "J661171": "Pachu",
    "J181767": "Marquinhoz",
    "J398073": "Hakimy",
    "J487469": "Vitynha",
    "J670681": "Nevez",
    "J810092": "Zaïre-Emeri",
    "J502670": "Kvaratskhelya",
    "J288230": "Dambélé",
    "J914562": "Doui",
    "J315858": "Donnaromma",
    "J406635": "Fodan",
    "J258004": "Diaz",
    "J486049": "Doko",
    "J418560": "Haalant",
    "J451276": "Szoboszlay",
    "J708265": "Barkola",
    "J349066": "Izak",
    "J495666": "Salibo",
    "J357662": "Ryce",
    "J433177": "Sako",
    "J258923": "Rashfort",
    "J108390": "Courtoix",
    "J357119": "Konadé",
    "J314353": "Alexander-Arnolt",
    "J413112": "Tchouamény",
    "J369081": "Valverdi",
    "J640428": "Kamavinga",
    "J371998": "Junyor",
    "J342229": "Mboppé",
    "J411975": "Kounté",
    "J357565": "Rodry",
    "J683840": "Pedry",
    "J646740": "Gavy",
    "J411295": "Raphynha",
    "J937958": "Yamel",
    "J182906": "Maignon",
    "J182913": "Rabiol",
    "J344695": "Upamekano",
    "J566723": "Olize",
    "J581678": "Bellinghem",
    "J132098": "Kene",
    "J17259": "Neuel",
    "J68290": "Neimar",
    "J148455": "Salih",
    "J28003": "Messy",
    "S137-07": "Ronaldu",
    "J88755": "Bruine",
    "J561613": "Garsía",
    "J598577": "Wirts",
    "J534033": "Allistar",
    "J480762": "Martínes",
    "J198116": "Dimarko",
    "J315853": "Bastony",
    "J357153": "Kosta",
    "J139208": "Dijc",
    "J487474": "Conseição",
    "J309400": "Haverts",
    "J350082": "Pyssardo",
    "J1047622": "Arıkan",
    "J351738": "Linkoln",
    "J384368": "Coluna",
    "J442258": "Nikolas",
    "J567217": "Collei",
    "J744917": "Yamashida",
    "J929090": "Frankulino",
    "S041-22": "Madeta",
    "J336077": "Bayındur",
    "J255901": "Paol",
    "J820374": "Mainuo",
    "J159471": "Gnabri",
    "J388198": "Schlotterbekk",
    "J357147": "Daloz",
}
PAIRS = {
    "a": "eo", "b": "vp", "c": "ks", "d": "t", "e": "ia", "f": "v",
    "g": "kj", "h": "n", "i": "ye", "j": "yg", "k": "cg", "l": "r",
    "m": "n", "n": "m", "o": "ua", "p": "b", "q": "k", "r": "l",
    "s": "z", "t": "d", "u": "o", "v": "bf", "w": "v", "x": "s",
    "y": "i", "z": "s",
}
STABLE = {"az", "as", "uy", "ij", "eu", "gh", "ge", "ou", "sh", "qu", "ph", "ey", "ai", "oo",
          "ng", "ei", "nd", "lh", "nh", "ch", "oa", "ie", "au", "ll", "ss", "th", "kh", "zh", "ck"}


def norm(s):
    return unicodedata.normalize("NFC", s.strip())


def key(s):
    s = s.casefold().translate(str.maketrans("ıłø", "ilo"))
    return "".join(c for c in unicodedata.normalize("NFD", s) if c.isalpha())


def variants(word):
    # Prioritize near-homophones, unaccented single letters and the second
    # half of the name. Conserve clusters, suffixes and the syllable count.
    lower = word.replace("İ", "I").lower()
    result = []
    for i, char in enumerate(lower):
        prev, following = lower[i - 1:i], lower[i + 1:i + 2]
        if char not in PAIRS or i == 0:
            continue
        for rank, alt in enumerate(PAIRS[char]):
            if alt in (key(prev), key(following)):
                continue
            if alt in "ck" and (following in ("e", "i", "y", "h", "í", "é") or prev == "s"):
                continue
            if alt == "y" and following and prev in "aeiou":
                continue
            edit = word[:i] + (alt.upper() if word[i].isupper() else alt) + word[i + 1:]
            score = 5 * i / len(word) - rank * 2
            if prev == char or following == char:
                score -= 20
            if prev + char in STABLE or char + following in STABLE:
                score -= 14
            if not following and char in "sztd" and prev in "aeiouúíélrn":
                score += 9
            if not following and char in "ieoy":
                score += 1
            if char + alt in ("kc", "ck", "iy", "yi", "sz", "zs", "wv", "vw"):
                score += 4
            if char in "aiueo" and prev not in "aeiou" and following and following not in "aeiou":
                score += 3
            if char in "hlrnmjg":
                score -= 5
            if char in "sztd" and (prev in "tsckhx" or following in ("c", "k", "t")):
                score -= 9
            if char == "i" and following in ("ć", "č", "c", "k"):
                score -= 8
            if not following and alt in "vpbhg":
                score -= 10
            if alt == "y" and "y" in lower:
                score -= 7
            score += hashlib.blake2b(edit.encode(), digest_size=1).digest()[0] / 27
            result.append((score, edit))
    yield from (edit for _, edit in sorted(result, reverse=True))
    for i in reversed(range(len(word))):
        if word[i].isalpha():
            for letter in "iyoeasnt":
                yield word[:i] + (letter.upper() if word[i].isupper() else letter) + word[i + 1:]


def split(name):
    match = re.fullmatch(r"(.*?)(\S+)( Jr\.)?", name)
    return match[1], match[2], match[3] or ""


def check_edit(real, alias):
    changes = [(a, b) for a, b in zip(real, alias, strict=True) if a != b]
    assert len(changes) == 1 and key(alias) != key(real), alias
    assert all(c.isalpha() for c in changes[0]) and split(real)[0] == split(alias)[0], alias


def build(source):
    index = json.loads(source.read_text(encoding="utf-8-sig"))
    owners, active = roster()
    originals = {uid: norm(v["nom"]) for uid, v in index.items()}
    fiction = {uid for uid in owners if uid.startswith("R")}
    assert originals.keys() | fiction == owners.keys() and not originals.keys() & fiction
    assert CHOICES.keys() <= originals.keys()
    used = {key(v[k]) for v in index.values() for k in ("nom", "nom_complet") if v.get(k)}
    # Protect every existing fictional name, including the 68 without a photo-based ID.
    teams = json.loads(Path(__file__).with_name("teams.json").read_text(encoding="utf-8-sig"))
    original_roster = {team * 100 + i: row[2] for team, _, _, players, *_ in teams
                       for i, row in enumerate(players, 1)}
    used.update(key(name) for name in original_roster.values())
    aliases = {}
    chosen = {}
    for uid in [*CHOICES, *sorted(originals.keys() - CHOICES.keys())]:
        name = originals[uid]
        prefix, word, suffix = split(name)
        if uid in CHOICES:
            word_alias = CHOICES[uid]
        elif word in chosen and key(prefix + chosen[word] + suffix) not in used:
            word_alias = chosen[word]
        else:
            word_alias = next(x for x in variants(word) if key(prefix + x + suffix) not in used)
        alias = prefix + word_alias + suffix
        check_edit(name, alias)
        assert not any(c in alias for c in '<>\n\r|;"\\') and alias[0] not in "+-=@"
        assert re.fullmatch(r"[A-Z0-9-]+", uid) and key(alias) not in used, alias
        chosen.setdefault(word, word_alias)
        aliases[uid] = alias
        used.add(key(alias))
    reserve = set(re.findall(r'add\(\d+, "([^"]+)"', (SHARED / "ReserveData.luau").read_text("utf8")))
    assert aliases.keys() - set(active.values()) == reserve
    assert len(aliases) == 3899 and len(fiction) == 68 and len(reserve) == 433
    club_names = {key(aliases.get(uid, original_roster[slot])) for slot, uid in active.items()
                  if slot // 100 <= 40 or 49 <= slot // 100 <= 136}
    assert len(club_names) == 128 * 26
    print(len(aliases), "unique aliases,", len(fiction), "unchanged original players,",
          len(active), "slots,", len(reserve), "reserves")
    return (
        "-- Generated by scripts/portraits/roster_names.py. Stable portrait ID -> display name.\n"
        'local preview = script.Parent:FindFirstChild("LocalNames")\n'
        'if preview and game.GameId == 0 and game:GetService("RunService"):IsStudio() then\n'
        "\treturn require(preview)\nend\n\nreturn table.freeze({\n"
        + "".join(f'\t["{uid}"] = "{aliases[uid]}",\n' for uid in sorted(aliases))
        + "})\n"
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=DEFAULT)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    output = build(args.source)
    if args.check:
        assert output == OUT.read_text(encoding="utf8"), "Regenerate RosterNames.luau"
    else:
        OUT.write_text(output, encoding="utf8", newline="\n")
