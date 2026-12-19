"""Private, hand-reviewed hair corrections after photo_audit.py.

Use the 2.59 silhouette measurements to shortlist ambiguous cuts (notably
17 and 25) and similar pairs. Check hairline, side volume, part, crown and
strand direction on the original shot before choosing a FootballerHair style.
No automatic relabeling by color, random assignment or photo export.
"""

import json
from hashlib import sha256
from pathlib import Path

WORK = Path("build/QA260")
# Combined checksum of the shots actually reviewed. Reassess the cuts if the
# chosen photos change, even when the roster keys are the same.
REVIEW = "56c68099cf477bd31c4bd3a4d94725cbd04080acfab6a16f3802d08b30dd3bd2"
CUTS = {
    # Existing short and parted styles.
    3: "J503883",
    13: "J205550 J337795 J670968 S142-03",
    14: "J1493868 J684116",
    15: "J1178769 J1494158 J670103 J867174 J903366",
    # Short crops and raised tops.
    17: "J1298534",
    18: "J834483",
    19: "J268176 J271187 J315666 S043-11",
    22: "J422051",
    26: "J158327 J406889 J555672 J765504 J875337",
    27: "J763090",
    28: "J266807 S139-23",
    29: "J1240382 J540306 J546225",
    30: "J198859",
    31: "J314965",
    32: "J1074990 J552912 J639390",
    # Brushed, forward fringes and side parts.
    33: "J290249 J553663",
    34: "J182420 J253341 J257987 J268302 J315253 J354173 J569845 J662740 J688207 J700031 J923205 S140-16",
    35: "J205544 J248271 J282429 J297194 J318077 J322873 J415912 J465105 J576024 J68465 J84301 S143-03",
    36: "J442891 J508994 J518802",
    37: "J107574 J137576 J263361 J280387 J286908 J342024 J537611 J590777 J646740 J719209 J879217 S048-02",
    38: "J237051 J370861 J406091 J43228",
    39: "J552955 J697845 J801693 J93763",
    41: "J1010296 J683812",
    44: "J1028782 J1076670 J570817 J617754 J677832 J883053",
    45: "J1265841 J215616 J706063 J766583",
    47: "J1296331 J140311 J465822 J534161",
    48: "J1031395 J1061515 J1184725 J1238722 J853491 J895609",
    49: "J724050 J830604",
    50: "J264176 J295086 J629853 J653725 J822074",
    51: "J360520 J431003 J938156",
    52: "J180579 J471154 J804282 J836775",
    53: "J1047622 J125004 J155396 J332798 J435001 J471988 J723240",
    55: "J1360186 J627212",
    # Close fades, tight curls, raised curls and full volume.
    57: "J370846 J373150 J585769 J657225 J792345 S142-05",
    58: "J102226 J170934 J376858 J550550 J581669",
    59: "J1105810",
    60: "J413658",
    61: "J977464",
    64: "J801989",
    65: "J421807 J434675 J654134",
    66: "J1220061 J392770 J890721",
    67: "J932187",
    68: "J597000 J980787 S141-21 S144-14",
    69: "J889435",
    72: "J596586 J652470",
    73: "J1108696",
    # Braids, twists and high knot.
    91: "J459466 S138-10",
    95: "S144-12",
    101: "J484547",
    112: "J912110",
}


def reviewed(data, existing):
    chosen = {}
    for cut, uids in CUTS.items():
        for uid in uids.split():
            if uid in chosen or existing.get(uid, {}).get("cut", cut) != cut:
                raise ValueError(f"{uid}: duplicate or previously retouched")
            chosen[uid] = cut

    shots = []
    for uid in sorted(chosen):
        row = data[uid]
        photo = next((p for p in row["photos"] if p["path"] == row["best"]), None)
        if not (
            photo
            and photo["used"]
            and photo["width"] >= 130
            and photo["quality"] >= 0.55
        ):
            raise ValueError(f"{uid}: source no longer reliable")
        shots.append(uid + ":" + photo["sha256"])
    if sha256("\n".join(shots).encode()).hexdigest() != REVIEW:
        raise ValueError("Reference set changed. Review the affected photos first.")
    return chosen


def main():
    data = json.loads((WORK / "photo_audit.json").read_text(encoding="utf-8"))
    existing = json.loads(
        Path(__file__).with_name("edits.json").read_text(encoding="utf-8")
    )
    picks = reviewed(data, existing)
    output = WORK / "hair.json"
    payload = json.dumps(picks, sort_keys=True, indent=2)
    if not output.exists() or output.read_text(encoding="utf-8") != payload:
        tmp = output.with_suffix(".tmp")
        tmp.write_text(payload, encoding="utf-8")
        tmp.replace(output)
    print(f"{len(picks)} corrections, {len(set(picks.values()))} styles")


if __name__ == "__main__":
    main()
