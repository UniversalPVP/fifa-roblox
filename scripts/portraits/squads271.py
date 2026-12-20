"""Resolve the 2.71 portrait list from the actual game slots, including reserves.
Run from the root after inventory269.py. Photos, full names and contact sheets
are private and belong only under build. Never use a display name as an ID.
"""
import json
from pathlib import Path
from inventory269 import collect, read

HERE = Path(__file__).parent
ROOT = Path("build/QA271")
CLUBS = {
    "FRA": ("SOL", "VES"), "ANG": ("WES", "IRO"), "ESP": ("ENC", "NIE"),
    "ITA": ("SET", "RIV"), "ALL": ("EIS", "WAL"), "BRE": ("EST", "COR"),
    "ARG": ("BRU", "BAR"), "JPN": ("KIT", "KOB"), "POR": ("LIS", "PTO"),
    "PBS": ("AMS", "ROT"), "BEL": ("BXL", "BCN"), "TUR": ("IST", "TRB"),
    "MAR": ("CAS", "RAB"), "SEN": ("DAK", "THI"), "MEX": ("MXV", "GDL"),
    "USA": ("MIA", "LAD"),
}


def make():
    cards, _ = collect()
    old = read(HERE / "selection269.json")
    previous = [uid for group in old.values() for uid in group]
    clubs = {club for pair in CLUBS.values() for club in pair}
    assert len(clubs) == 32 and clubs == (set(old) - set(CLUBS)) | {"DAK", "THI"}
    teams = {code: name for _, code, name, _, national in read(HERE / "teams.json")
             if national or code in clubs}
    assert teams.keys() == clubs | CLUBS.keys()
    picks = {k: [None] * 26 for k in teams}
    for uid, slots in cards.items():
        for row in slots:
            team, pos = row["code"], row["slot"]
            if team in picks and pos:
                assert picks[team][pos - 1] is None
                picks[team][pos - 1] = uid
    for team, roster in picks.items():
        assert None not in roster and len(set(roster)) == 26, team
    ids = list(dict.fromkeys(uid for roster in picks.values() for uid in roster))
    assert set(previous) <= set(ids)
    extra = [uid for uid in ids if uid not in previous]
    data = read(ROOT.parent / "QA269/Inventaire.json")
    missing, original = [], []
    for uid in ids:
        r = data[uid]
        if r["best"]:
            if not Path(r["best"]).is_file():
                raise FileNotFoundError(r["best"])
        elif uid.startswith("R"):
            original.append(uid)
        else:
            missing.append(uid)
    assert (len(ids), len(extra), len(missing), len(original)) == (1116, 1028, 38, 9)
    return dict(picks=picks, all=ids, extra=extra, missing=missing, original=original,
                teams=teams, previous=previous)


if __name__ == "__main__":
    ROOT.mkdir(exist_ok=True, parents=True)
    for name, entries in make().items():
        (ROOT / (name + ".json")).write_text(json.dumps(entries), encoding="utf-8")
        print(name, len(entries))
