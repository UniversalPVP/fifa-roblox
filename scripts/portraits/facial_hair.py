"""Measure separate lip, chin and jaw hair from the local portrait collection.

Run from the repo root after photo_audit.py. Only new values relative to
PortraitData are exported. Existing edits and the four hand-shaped portraits
remain authoritative. The optional --cached flag reuses one local audit run.
No public names, images or landmarks in the exported edits.
"""

import hashlib
import json
import re
import sys
import time
from pathlib import Path

import cv2 as cv
import numpy as np
from PIL import Image

ROOT = Path("build/QA261")
CACHE = ROOT / "whisker_readings.json"
AUDIT = Path("build/QA260/photo_audit.json")


def capture():
    from analyse import base, face, inventory, read

    ROOT.mkdir(exist_ok=True, parents=True)
    photos = json.loads(AUDIT.read_text("utf8"))
    cache = json.loads(CACHE.read_text("utf8")) if CACHE.exists() else {}
    first = time.monotonic()
    keys = [uid for uid, row in photos.items() if row["metrics"]]
    for i, uid in enumerate(keys):
        expected = [ph["sha256"] for ph in photos[uid]["photos"] if ph["used"]]
        if uid in cache and [ent[1] for ent in cache[uid]] == expected:
            continue
        data = []
        for photo in photos[uid]["photos"]:
            if not photo["used"]:
                continue
            path = (base / photo["path"]).resolve()
            assert (
                path.is_relative_to(base)
                and inventory[photo["path"]]["Identifiant"] == uid
            )
            buf = path.read_bytes()
            assert hashlib.sha256(buf).hexdigest() == photo["sha256"]
            bgr = cv.imdecode(np.frombuffer(buf, np.uint8), cv.IMREAD_COLOR)
            if bgr is None:
                with Image.open(path) as decoded:
                    bgr = cv.cvtColor(
                        np.array(decoded.convert("RGB")), cv.COLOR_RGB2BGR
                    )
            h, w = bgr.shape[:2]
            s = min(1.0, 1200 / max(w, h))
            im = cv.resize(bgr, None, fx=s, fy=s, interpolation=cv.INTER_AREA)
            rgb = cv.cvtColor(im, cv.COLOR_BGR2RGB)
            points = face.detect(read(rgb)).face_landmarks
            h, w = rgb.shape[:2]
            if not points and w >= 600 and h >= 420:
                for x, y in [(0, 0), (0, h // 3), (w // 3, 0), (w // 3, h // 3)]:
                    piece = rgb[y : y + 2 * h // 3, x : x + 2 * w // 3]
                    points = face.detect(read(piece)).face_landmarks
                    if len(points) == 1:
                        for a in points[0]:
                            a.x = (a.x * piece.shape[1] + x) / w
                            a.y = (a.y * piece.shape[0] + y) / h
                        break
            if len(points) != 1:
                continue
            p = np.array([[a.x * w, a.y * h] for a in points[0]])
            data.append(
                [photo["quality"], photo["sha256"], measure(rgb, p, photo["width"])]
            )
        cache[uid] = data
        if i % 200 == 0:
            CACHE.write_text(json.dumps(cache, separators=(",", ":")))
            print(i, round(time.monotonic() - first, 2), flush=True)
    cache = {uid: cache[uid] for uid in keys}
    CACHE.write_text(json.dumps(cache, separators=(",", ":")))
    print("sampled", len(cache), sum(map(len, cache.values())), flush=True)
    return cache


def measure(rgb, p, w):
    # Both sides sampled independently to distinguish lighting, lip and beard.
    coords = []
    for ids in (
        (
            50,
            101,
            205,
            206,
            187,
            209,
            147,
            172,
            136,
            150,
            149,
            176,
            148,
            61,
            185,
            40,
            39,
            37,
            98,
        ),
        (
            280,
            330,
            425,
            426,
            411,
            429,
            376,
            397,
            365,
            379,
            378,
            400,
            377,
            291,
            409,
            270,
            269,
            267,
            327,
        ),
    ):
        (
            c1,
            c2,
            c3,
            c4,
            c5,
            _c6,
            c7,
            j1,
            j2,
            j3,
            j4,
            j5,
            j6,
            corner,
            edge,
            arc,
            lip,
            peak,
            wing,
        ) = p[list(ids)]
        base = p[2]
        up = base - p[0]
        zones = [
            [c1, c2, c3, (c3 + c1) * 0.5],
            [c3, c4, (c3 + c5) * 0.5, (c3 + wing) * 0.5],
            [corner * 0.85 + c3 * 0.15, edge * 0.67 + c3 * 0.33, (c3 + c4) * 0.5, c5],
            [q + up * 0.31 for q in (peak, lip, arc, edge)],
            [q + up * 0.54 for q in (peak, lip, arc, edge)],
            [q + up * 0.12 for q in (peak, lip, arc, edge)],
            [q + up * 0.29 for q in (arc, edge, corner)],
            [q * 0.67 + corner * 0.33 for q in (j1, j2, j3, j4)],
            [q * 0.83 + corner * 0.17 for q in (j1, j2, j3, j4)],
            [q * 0.84 + p[17] * 0.16 for q in (j4, j5, j6, p[152])],
            [p[152] * 0.72 + p[17] * 0.28, p[175], p[199], p[175] * 0.77 + j5 * 0.23],
            [p[18], p[200], p[199], p[200] * 0.7 + j5 * 0.3],
            [q * 0.72 + c7 * 0.28 for q in (j1, j2, j3, j4)],
            [corner * 0.55 + q * 0.45 for q in (c5, c7, j1, j2)],
        ]
        coords.append([(z + [z[-1]])[:4] for z in zones])
    pts = np.array(coords, np.float32)
    co = np.arange(-2, 3, dtype=np.float32) * 0.006 * w
    grid = pts[..., None, None, :] + np.stack(np.meshgrid(co, co), axis=-1)
    samples = (
        cv.remap(
            rgb,
            grid.reshape(-1, 5, 2),
            None,
            cv.INTER_LINEAR,
            borderMode=cv.BORDER_REFLECT,
        )
        .reshape(2, -1, 4, 5, 5, 3)
        .astype(np.float32)
    )
    luma = samples @ np.array([0.3, 0.57, 0.13], np.float32)
    lum = luma.mean((2, 3, 4))
    red = (samples[..., 0] - samples[..., 2]).mean((2, 3, 4))
    texture = np.abs(np.diff(luma, 2, axis=3)).mean((2, 3, 4))
    return (
        np.stack([lum, red, texture], axis=2).round(1).astype(float).round(1).tolist()
    )


# Manually assessed local reference photos. 1st digit upper lip (none / fine / full).
# 2nd digit beard (none / shadow / full / chin only). No names or photos exported.
ANNOTATIONS = {
    "J1004725": "34",
    "J565016": "11",
    "J787618": "11",
    "J408562": "12",
    "J578804": "11",
    "J489935": "11",
    "J991268": "11",
    "J379114": "23",
    "J1008456": "24",
    "J64246": "34",
    "S143-13": "11",
    "S139-13": "24",
    "S048-13": "11",
    "J242086": "21",
    "J181136": "11",
    "J366194": "33",
    "J173491": "23",
    "J361066": "23",
    "J310458": "12",
    "S042-15": "12",
    "J215390": "24",
    "J836775": "11",
    "J501275": "11",
    "J1213080": "11",
    "J1089956": "34",
    "J226049": "22",
    "J351749": "24",
    "J332829": "33",
    "J800363": "33",
    "J1108466": "11",
    "J1000777": "11",
    "J122635": "33",
    "S048-04": "11",
    "J805595": "14",
    "J892932": "11",
    "J857482": "21",
    "J1231230": "11",
    "J520624": "34",
    "J578680": "11",
    "S142-16": "14",
    "J781812": "33",
    "J381950": "12",
    "J302643": "11",
    "J1024926": "11",
    "J1197308": "23",
    "J930781": "11",
    "J290262": "21",
    "J920585": "11",
    "J402733": "32",
    "J483046": "22",
    "J165784": "11",
    "J918268": "33",
    "J409472": "34",
    "J611855": "34",
    "S141-20": "23",
    "J161056": "12",
    "J1355268": "11",
    "J72768": "11",
    "J376083": "23",
    "J881014": "11",
    "J796297": "14",
    "J1114155": "11",
    "J1024063": "11",
    "J1296331": "11",
    "J500309": "11",
    "J1215798": "11",
    "J1163303": "24",
    "S140-16": "33",
    "J292818": "33",
    "J290249": "32",
    "J702869": "23",
    "J910220": "11",
    "J673492": "33",
    "J536507": "22",
    "J728516": "24",
    "J1308937": "33",
    "J453121": "24",
    "J504107": "14",
    "J562560": "33",
    "J1231221": "11",
    "J432558": "11",
    "J357983": "12",
    "J287863": "11",
    "J536480": "33",
    "J1229848": "11",
    "J550829": "34",
    "J530851": "11",
    "J242359": "21",
    "J675776": "11",
    "J596415": "24",
    "J810092": "23",
    "J568377": "13",
    "J775605": "11",
    "J708454": "21",
    "J237051": "31",
    "J474249": "33",
    "J158327": "22",
    "J699771": "21",
    "J926491": "11",
    "J1018750": "14",
    "J724025": "11",
    "J257987": "33",
    "J188888": "24",
    "J568546": "11",
    "J1297674": "11",
    "J756990": "23",
    "J561613": "33",
    "J512690": "34",
    "J838829": "11",
    "J321528": "24",
    "J1455404": "11",
    "J346478": "33",
    "S138-05": "11",
    "J476339": "11",
    "J915094": "11",
    "J490884": "23",
    "J917911": "34",
    "J659516": "34",
    "J534084": "11",
    "J347913": "33",
    "J524929": "14",
    "J417228": "11",
    "J568693": "24",
    "J569845": "33",
    "J609381": "21",
    "J792345": "33",
    "J538996": "23",
    "S139-17": "11",
    "J1112904": "11",
    "J276496": "33",
    "S044-16": "11",
    "J583917": "24",
    "J1398491": "11",
    "J997903": "11",
    "J17259": "12",
    "J1063811": "11",
    "J325598": "11",
    "J585982": "33",
    "J834487": "22",
    "J538642": "11",
    "J649679": "11",
    "J341429": "23",
    "S044-28": "24",
    "J1082543": "24",
    "J297194": "11",
    "J373174": "21",
    "J406091": "23",
    "J1440454": "34",
    "J1095178": "11",
    "J199321": "11",
    "J620317": "34",
    "J652470": "11",
    "J188862": "24",
    "J1116605": "24",
    "J1185046": "14",
    "J393565": "11",
    "J909998": "11",
    "J934878": "11",
    "J663290": "23",
    "J867137": "11",
    "J585958": "24",
    "J810062": "33",
    "J160700": "11",
    "J353404": "34",
    "J148928": "23",
    "J1046966": "11",
    "J1019744": "22",
    "J544472": "33",
    "J948278": "11",
    "S140-17": "22",
    "J1000674": "11",
    "J1259085": "11",
    "J221316": "11",
    "J321239": "14",
    "J1046963": "11",
    "J775243": "11",
    "J253341": "11",
    "J552472": "11",
    "S140-20": "22",
    "J140808": "11",
    "J124080": "22",
    "J345004": "22",
    "J552638": "34",
    "J293228": "21",
    "J325443": "11",
    "J720443": "34",
    "J370846": "11",
    "J435338": "24",
    "J319691": "11",
    "J286339": "23",
    "J240306": "33",
    "J375137": "24",
    "S046-23": "24",
    "J159088": "33",
    "J1251507": "11",
    "J268670": "14",
    "J491693": "11",
    "J192616": "33",
    "J1187629": "11",
    "S137-22": "23",
    "J508643": "23",
    "J610442": "12",
    "S044-10": "11",
    "J198589": "33",
    "J817665": "33",
    "J820374": "11",
    "J340205": "22",
    "S139-10": "11",
    "J597092": "11",
    "J476344": "33",
    "J1160753": "21",
    "J1028782": "11",
    "S141-24": "14",
    "J697056": "11",
    "J1426239": "11",
    "J243028": "11",
    "J429564": "33",
    "J415645": "11",
    "J378947": "33",
    "J946093": "11",
    "J480774": "11",
    "J463603": "11",
    "J212275": "11",
    "J1061282": "11",
    "J1095107": "11",
    "J1107726": "23",
    "J570574": "11",
    "J728924": "11",
    "J1496567": "11",
    "J596153": "14",
    "J213751": "23",
    "J578391": "33",
    "J978197": "23",
    "S045-12": "33",
    "J249102": "23",
    "J683514": "11",
    "J745200": "11",
    "J357565": "24",
    "J75489": "33",
    "J285548": "11",
    "J644782": "11",
    "J970209": "33",
    "J409884": "11",
    "J1083073": "24",
    "J795738": "11",
    "J617754": "11",
    "J387990": "22",
    "J628366": "23",
    "J291750": "21",
    "J748601": "11",
    "J833270": "11",
    "J167721": "24",
    "J521474": "23",
    "J589484": "11",
    "J1004726": "34",
    "J816149": "24",
    "J422051": "24",
    "J401923": "14",
    "J43228": "22",
    "J439750": "23",
    "J827711": "24",
    "J659459": "24",
    "J363253": "33",
    "J205550": "23",
    "J12282": "23",
    "J490362": "11",
    "J588635": "24",
    "J902813": "11",
    "J789533": "24",
    "J926766": "23",
    "J250543": "22",
    "J1496272": "11",
    "J556906": "22",
    "J945763": "11",
    "J501877": "23",
    "J496268": "34",
    "J1265612": "21",
    "J640558": "23",
    "J659518": "24",
    "J1009440": "11",
    "J645955": "31",
    "J429927": "11",
    "J412365": "11",
    "J706063": "11",
    "J562058": "11",
    "J1045986": "12",
    "J635864": "33",
    "J802857": "11",
    "J275683": "23",
    "J1437503": "11",
    "J953857": "21",
    "J597000": "11",
    "S138-07": "34",
    "J72047": "11",
    "J900909": "24",
    "J1002520": "34",
    "J1009281": "33",
    "J1010296": "34",
    "J101294": "33",
    "J1016015": "24",
    "J1026014": "33",
    "J1027244": "23",
    "J1028125": "34",
    "J1036559": "33",
    "J1047098": "34",
    "J107010": "34",
    "J1071244": "34",
    "J107444": "33",
    "J107574": "33",
    "J1091037": "34",
    "J1115017": "34",
    "J1125691": "33",
    "J1133040": "33",
    "J114422": "33",
    "J1150567": "23",
    "J1158466": "24",
    "J1178926": "33",
    "J118689": "33",
    "J119031": "33",
    "J1221317": "21",
    "J1223636": "34",
    "J1246034": "34",
    "J125004": "23",
    "J125165": "32",
    "J1253927": "34",
    "J1256755": "34",
    "J1261029": "21",
    "J126557": "33",
    "J129581": "34",
    "J145707": "22",
    "J149436": "33",
    "J149490": "33",
    "J1564666": "33",
    "J156990": "34",
    "J158946": "33",
    "J159471": "23",
    "J160938": "31",
    "J169880": "31",
    "J174344": "34",
    "J176936": "33",
    "J177009": "23",
    "J181380": "33",
    "J181778": "33",
    "J182720": "33",
    "J183969": "33",
    "J185966": "33",
    "J186233": "33",
    "J189876": "33",
    "J190185": "33",
    "J190280": "23",
    "J193082": "34",
    "J197981": "23",
    "J198008": "34",
    "J1002283": "21",
    "J1006467": "24",
    "J1015089": "24",
    "J1024694": "21",
    "J103427": "34",
    "J1044893": "21",
    "J1047622": "34",
    "J1048590": "21",
    "J1052286": "23",
    "J1068110": "14",
    "J106987": "34",
    "J1070983": "24",
    "J1072017": "34",
    "J1073699": "24",
    "J1079183": "24",
    "J1080555": "21",
    "J1082631": "24",
    "J1086419": "24",
    "J1092620": "14",
    "J1093496": "24",
    "J1097843": "33",
    "J110292": "22",
    "J110923": "24",
    "J111819": "23",
    "J1119868": "24",
    "J1128099": "11",
    "J1128512": "24",
    "J1130508": "24",
    "J1130800": "22",
    "J1142382": "32",
    "J1159864": "24",
    "J1162374": "14",
    "J1171460": "21",
    "J1176227": "21",
    "J1177162": "23",
    "J1183719": "11",
    "J1186442": "23",
    "J1189079": "24",
    "J119211": "23",
    "J1200424": "24",
    "J1200640": "34",
    "J1200702": "23",
    "J1203845": "24",
    "J1206824": "11",
    "J1220141": "22",
    "J1222592": "21",
    "J1236856": "24",
    "J1247360": "11",
    "J125714": "23",
    "J1260202": "21",
    "J127189": "23",
    "J1275274": "21",
    "J129554": "11",
    "J129687": "14",
    "J129693": "24",
    "J1318279": "34",
    "J1320230": "24",
    "J132098": "33",
    "J1203849": "34",
    "J1223334": "21",
    "J1231993": "14",
    "J1261753": "24",
    "J1306455": "11",
    "J1311408": "24",
    "J1334156": "24",
    "J1352760": "11",
    "J1353447": "21",
    "J1353890": "33",
    "J1365842": "11",
    "J1401866": "14",
    "J1443488": "34",
    "J1448256": "24",
    "J1496489": "24",
    "J1496854": "24",
    "J1498219": "24",
    "J1539099": "33",
    "J167329": "34",
    "J170934": "34",
    "J178941": "14",
    "J181767": "24",
    "J182712": "14",
    "J191949": "23",
    "J192565": "34",
    "J192735": "23",
    "J197929": "22",
    "J207561": "24",
    "J215094": "34",
    "J222010": "22",
    "J222565": "24",
    "J225693": "34",
    "J228948": "14",
    "J229012": "14",
    "J232015": "24",
    "J235610": "34",
    "J235863": "24",
    "J236471": "22",
    "J238120": "34",
    "J248349": "24",
    "S144-01": "33",
    "J1416379": "11",
    "S047-23": "11",
    "J720791": "11",
    "J178984": "22",
    "J288259": "33",
    "J986291": "11",
    "J1086619": "11",
    "J477109": "11",
    "J360518": "12",
    "S143-20": "11",
    "J435062": "11",
    "J926952": "11",
    "J126414": "23",
    "J570817": "23",
    "J401571": "33",
    "J662261": "34",
    "J710671": "11",
    "S048-14": "11",
    "J536722": "33",
    "J93827": "33",
    "J994256": "11",
    "S046-26": "24",
    "J419096": "11",
    "J579287": "11",
    "J385105": "22",
    "J550581": "11",
    "J853278": "11",
    "J417610": "11",
    "J207854": "33",
    "J241481": "33",
    "J1145176": "11",
    "J322174": "11",
    "J296428": "33",
    "J426685": "11",
    "J971570": "11",
    "J729010": "14",
    "J353796": "11",
    "J347900": "11",
    "J271187": "11",
    "J568373": "24",
    "J421427": "11",
    "J1076815": "11",
    "S144-06": "23",
    "J235448": "33",
    "J384587": "33",
    "J890719": "14",
    "J196948": "11",
    "J257732": "23",
    "J411295": "34",
    "J749231": "11",
    "J1251698": "11",
    "J278359": "33",
    "S139-23": "23",
    "J1126312": "11",
    "J590655": "11",
    "J392770": "34",
    "J1129950": "11",
    "S044-32": "11",
    "J668966": "14",
    "S047-03": "33",
    "J1172424": "11",
    "J592979": "33",
    "J277318": "33",
    "J569598": "24",
    "J569500": "11",
    "J647484": "11",
    "J923667": "11",
    "J872317": "21",
    "J805889": "11",
    "J478365": "24",
    "J1092964": "11",
    "J205544": "11",
    "J436385": "22",
    "J627442": "11",
    "J421807": "34",
    "J515653": "14",
    "J74857": "21",
    "J877139": "11",
    "J936238": "11",
    "J221978": "11",
    "S143-02": "11",
    "J1260851": "11",
    "J981400": "11",
    "J1160378": "11",
    "J764859": "11",
    "J1305914": "11",
    "J390379": "23",
    "J661126": "21",
    "J1057563": "14",
    "J275412": "33",
    "J334055": "33",
    "J354173": "23",
    "J217115": "33",
    "J371256": "11",
    "J432953": "24",
    "J239255": "33",
    "J121483": "33",
    "J318528": "34",
    "J1240380": "11",
    "J71401": "11",
    "S048-05": "24",
    "J580193": "14",
    "J638269": "33",
    "J742201": "14",
    "J1208378": "21",
    "J699592": "11",
    "J936271": "11",
    "J1106217": "11",
    "S138-19": "24",
    "J487469": "34",
    "J638649": "11",
    "J339328": "24",
    "J209808": "11",
    "J654144": "11",
    "J99397": "34",
}
PILOTS = {"J1390649", "J342229", "S137-07", "J418560"}


def features(a):
    l, r, t = np.asarray(a).transpose(2, 0, 1)
    skin = l[:, :2].mean(1, keepdims=True)
    color = r[:, :2].mean(1, keepdims=True)
    # Differences between the two sides handle directional lighting. Contrast vs
    # cheek, loss of chroma and high frequency texture are complementary cues.
    patches = np.hstack(
        [
            (skin - l[:, 2:]) / (skin + 10),
            (color - r[:, 2:]) / (np.abs(color) + 15),
            (t[:, 2:] + 1) / (t[:, :2].mean(1, keepdims=True) + 1),
            (l[:, 3:7] - l[:, 7:11]) / (skin + 10),
            (l[:, 7:11] - l[:, 10:11]) / (skin + 10),
        ]
    )
    return np.r_[patches.mean(0), patches.min(0)]


def classify(X, train, y):
    cv.setRNGSeed(261)
    tree = cv.ml.RTrees_create()
    tree.setTermCriteria((cv.TERM_CRITERIA_MAX_ITER, 200, 0))
    tree.setMaxDepth(8)
    tree.setMinSampleCount(3)
    tree.setActiveVarCount(7)
    tree.train(X[train], cv.ml.ROW_SAMPLE, y[train])
    votes = tree.getVotes(X, 0)
    assert np.array_equal(votes[0], np.arange(1, votes.shape[1] + 1))
    return votes[1:] / votes[1:].sum(1, keepdims=True)


def predict(cache):
    cv.setNumThreads(1)
    uids = sorted(uid for uid, v in cache.items() if v)
    X = np.float32(
        [
            np.average(
                [features(a) for q, h, a in cache[uid]],
                weights=[max(0.1, q) ** 2 for q, h, a in cache[uid]],
                axis=0,
            )
            for uid in uids
        ]
    )
    known = np.array([i for i, uid in enumerate(uids) if uid in ANNOTATIONS])
    print("sample / measured", len(known), len(uids))
    scores = []
    for field in [0, 1]:
        y = np.int32([ANNOTATIONS.get(uid, "00")[field] for uid in uids])
        # Five disjoint holdouts by identity. No training photo for a held-out player.
        predictions = np.zeros(len(y))
        for test in np.array_split(known, 5):
            p = classify(X, np.setdiff1d(known, test), y)
            predictions[test] = np.argmax(p[test], axis=1) + 1
        print("CV", field)
        print(np.histogram2d(y[known], predictions[known], bins=len(set(y[known])))[0])
        scores.append(classify(X, known, y))
    raw = {}
    for path in Path("src/shared/PortraitData").glob("[0-9]*.luau"):
        raw.update(re.findall(r'\["([^"]+)"\] = "(\w+)"', path.read_text()))
    edits = json.loads(Path("scripts/portraits/edits.json").read_text("utf8"))
    out = {}
    for uid, u, b in zip(uids, *scores):
        if uid in PILOTS or uid not in raw:
            continue
        stache = None
        beard = None
        if uid in ANNOTATIONS:
            stache, beard = map(int, ANNOTATIONS[uid])
        elif max(q for q, h, a in cache[uid]) >= 0.34:
            if u[2] > 0.51:
                stache = 3
            elif u[0] < 0.24:
                stache = 2
            elif u[0] > 0.84:
                stache = 1
            if b[3] > 0.57:
                beard = 4
            elif b[2] > 0.58:
                beard = 3
            elif b[0] > 0.83:
                beard = 1
            elif b[1] > 0.55 or (b[0] < 0.18 and b[3] < 0.25 and b[2] < 0.45):
                beard = 2
        changes = {
            name: x
            for name, x, idx in (("stache", stache, 15), ("beard", beard, 14))
            if x and int(raw[uid][idx]) != x and name not in edits.get(uid, {})
        }
        if changes:
            out[uid] = changes
    print(len(out), "changes")
    for field in ["stache", "beard"]:
        print(
            field, [sum(v.get(field) == n for v in out.values()) for n in range(1, 5)]
        )
    (ROOT / "facial_hair.json").write_text(json.dumps(out, indent=2) + "\n", "utf8")


if __name__ == "__main__":
    predict(
        json.loads(CACHE.read_text("utf8")) if "--cached" in sys.argv else capture()
    )
