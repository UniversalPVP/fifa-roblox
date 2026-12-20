"""Offline material and facial hair study using local photos. See README for the existing Python environment.
Input biometric landmarks and proof sheets stay under build. Only cosmetic controls enter the game.
"""
import argparse
import hashlib
import json
from pathlib import Path
import cv2 as cv
import numpy as np
from PIL import Image, ImageOps

root = Path("build/QA271")
out = root / "study"
out.mkdir(exist_ok=True)
target = Path("src/shared/PortraitStudyClubs.luau")


def load(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def source():
    roster = load(Path("build/QA269/Inventaire.json"))
    ids = load(root / "extra.json")
    original = sum(load(Path(__file__).with_name("selection269.json")).values(), [])
    assert not set(original).intersection(ids)
    assert len(set(ids)) == len(ids)
    return roster, [uid for uid in ids if roster[uid]["best"]]


def acquire():
    from analyse import face, read
    roster, ids = source()
    diagnostics = {}
    canvas = None
    for i, uid in enumerate(ids):
        row = roster[uid]
        if i % 100 == 0:
            canvas = np.zeros((10 * 146, 10 * 135, 3), np.uint8)
        entry = None
        for photo in dict.fromkeys([row["best"]] + row["photos"]):
            filename = Path(photo)
            digest = hashlib.sha256(filename.read_bytes()).hexdigest()
            assert any(r["sha256"] == digest for r in row["photoDetails"]), uid
            with Image.open(filename) as raw:
                im = ImageOps.exif_transpose(raw).convert("RGB")
                im.thumbnail((1300, 1300))
                image = np.array(im)
            candidates = [image]
            if min(image.shape[:2]) < 260:
                candidates.append(cv.resize(image, None, fx=2, fy=2, interpolation=cv.INTER_CUBIC))
            for rgb in candidates:
                faces = face.detect(read(rgb)).face_landmarks
                if len(faces) != 1:
                    continue
                h, w = rgb.shape[:2]
                pts = np.array([[a.x * w, a.y * h, a.z * w] for a in faces[0]])
                size = np.linalg.norm(pts[454] - pts[234])
                if size < 60 or min(pts[152,1], h) <= max(pts[10,1], 0):
                    continue
                entry = dict(sha=digest, points=np.round(pts,4).tolist(), scale=w/image.shape[1])
                break
            if entry:
                break
        if entry:
            diagnostics[uid] = entry
            eye = pts[168, :2]
            x0, y0 = np.int32(eye - size*np.array([0.58,0.42]))
            x1, y1 = np.int32(eye + size*np.array([0.58,0.84]))
            crop = rgb[max(y0,0):y1,max(x0,0):x1]
        else:
            crop = image
        col, rownum = i % 10, i // 10 % 10
        patch = cv.resize(crop, (134,145), interpolation=cv.INTER_AREA)
        canvas[rownum*146:rownum*146+145, col*135:col*135+134] = patch
        cv.putText(canvas, str(i), (col*135+1,rownum*146+13), cv.FONT_HERSHEY_SIMPLEX, .43, (0,0,0), 3)
        cv.putText(canvas, str(i), (col*135+1,rownum*146+13), cv.FONT_HERSHEY_SIMPLEX, .43, (255,255,255), 1)
        if i % 100 == 99 or i == len(ids)-1:
            cv.imwrite(str(out / f"photos{i//100}.jpg"), cv.cvtColor(canvas,cv.COLOR_RGB2BGR), [cv.IMWRITE_JPEG_QUALITY,96])
            print(i, "photos",len(diagnostics), "detected", flush=True)
    (out/"points.json").write_text(json.dumps(diagnostics), encoding="utf-8")
    print("Inspect separately", [uid for uid in ids if uid not in diagnostics])

# Visual annotations made on the actual source for each identity, before the
# colour sampling stage. The first digit describes upper lip coverage:
# clean / faint / distinct / dense. The second describes growth on the face:
# clean / slight shadow / stubble / trimmed / full / long / light chin /
# goatee / heavier goatee / linked moustache and goatee.
GROUPS = {
    "00": """J1206824 J1164662 J670681 J126664 J1074986 J567576 J648195 J486049 J763079
             J743413 J701057 J1005575 J1187640 J1004301 J1086619 J341092 J1045123 J146310
             J434675 J922462 J845289 J935231 J413112 J404839 J1375227 J412363 J971570
             J811778 J321528 J1063338 J291417 J636688 J962110 J646740 J503733 J705395
             J326330 J1018912 J1018920 J1105549 J1259085 J459658 J934878 J413565 J191891
             J887638 J503991 J939745 J1058363 J1058368 J349599 J631007 J1136279 J1497653
             J353892 J579287 J370789 J1141179 J1058359 J578392 J408574 J883007 J1275068
             J1311594 J592735 J428783 J435485 J1324003 J79960 J215616 J974374 J354145
             J849582 J745191 J588989 J1253807 J1115722 J563692 J1268048 J831161 J842910
             J665101 J1236677 J493000 J1291699 J982633 J1291698 J514120 J1000669 J661154
             J54534 J1138089 J1261395 J1000666 J1000684 J576028 J491701 J1231188 J323831
             J683271 J645847 J295059 J633517 J1416379 J679113 J656565 J1023983 J308651
             J1233867 J909998 S041-13 S041-01 S042-13 J258923 J820374 J709187 J293385
             S044-04 J502821 S044-16 J1058366 S044-12 S044-13 J930781 S044-10 S044-11
             S044-17 S044-20 J964087 S044-15 S044-22 J988964 S045-21 S045-25 S046-16
             S046-18 J16306 J948294 S047-26 S047-08 J643574 J589128 S048-15 S048-01
             S048-17 S048-13 S048-25 S048-09 S048-12 J489364 J404379 J843877 J353969
             J910181 J79517 J1126316 J1126312 J641208 J1057613 J1000777 J262016 J670103
             J1000674 J504072 J605396 J1134199 J1092964 J1464920 J623325 J1233701 J425918
             J877139 J1162012 J991268 J491693 J365394 J520662 J921533 J575716 J1228661
             J559327 J987366 J765743 J658536 J923667 J374326 J553282 J617060 J867357
             J920585 J961937 J897510 J728924 J170646 J1293975 J1231931 J981196 J698164
             J1301775 J743381 J1084539 J1054839 J1129950 J1122795 J711999 J332798 J929090
             J1054214 J207877 J1174140 J667970 J1338336 J635927 J1055358 J1263222 J1476009
             J1100594 J400173 J465818 J351505 J819874 J687558 J668179 J668496 J356099
             J572705 J652470 J1015624 J71401 J699797 J1095597 J704556 J811373 J282927
             J636066 J955223 J160700 J832308 J274963 J599732 J686445 J724443 J1046464
             J999364 J642759 J1382553 J1046966 J1213080 J1317620 J1007387 S139-17 S139-10
             S140-07 S140-18 S141-09 S142-15 S142-08 J1061282 S142-24 S142-25 S142-21
             S142-04 J401356 S143-05 J889435 S143-14 S143-12 J344854 S143-19 S143-20
             S143-02 J500309 S144-11 S144-20 S144-16""",
    "01": """J398184 J776303 J926993 J654918 J623095 J802857 J401340 S138-12 S138-15
             J372267 S143-08""",
    "02": """S139-05""",
    "05": """J139503 J420210""",
    "06": """J581669 J661171 J1193405 J1053208 J1071596 J484547 J1108466 J890290 J640428
             J44058 J636703 J487474 J487969 J401922 J610417 J1193868 J203394 J1243852
             J433177 J413403 S044-09 J467992 S046-21 J742201 S048-14 S048-22 J431003
             J537844 J1086258 J701055 J987370 J1353447 J574569 J893661 J706963 J648779
             J1223334 J1048118 J272855 J395234 J1472095 J1615993 J688593 J1260851 J504113
             J1225124 J983022 J1008508 J674054 J744586 S138-06 S138-05 J249565 S141-23
             S141-26 J910905 S143-22 S143-13 J361104""",
    "07": """J796297 J190756 S043-11 J985825 J1496834 S138-01""",
    "10": """J1183719 J920470 J616341 J745200 J1390649 J205927 J196948 J608172 J655006
             J381950 J1179195 J741238 J607720 J503482 J1118495 J1070018 J1075577 J1193849
             J1074990 J707447 J552185 J483446 J373373 J1384266 J339699 J893850 J1231221
             J353785 J315666 J501742 J310822 J309473 J469952 S042-17 J346314 S043-12
             S044-18 S044-01 S046-24 J242359 S048-04 J598791 S048-07 S048-26 S048-19
             J489404 J867174 J140311 J867137 J452607 J699592 J243028 J74857 J1242209
             J1016034 J667995 J743122 J717329 J708454 J578680 J1322006 J1396595 J892611
             J859133 J494268 J1496272 J1496850 J959193 J802855 J575367 J694158 J1127591
             J994267 J268176 J504152 J637632 J282429 J661269 J661094 S138-24 J548254
             S139-06 S139-24 S142-19 S142-18 S142-23 S144-18""",
    "11": """J182712 J792380 J161056 J397458 J353108 J1019744 J553663 J323945 J186590
             J282411 J315853 J232454 S045-13 J406625 S047-14 S048-06 S048-03 J489081
             J407098 J534161 J42205 J318077 J401572 S139-21 S140-01 S141-01 J334042
             J627207""",
    "12": """J807165 J659089 J350219 J116648 J182913 J566723 J76158 J53015 J262262
             J642758 J266807 J60410 J743515 S042-15 J423440 S045-08 J355915 S047-11
             J468309 J182932 J283196 J326150 J1302966 J366143 J690681 J858719 J357147
             S138-13 S143-06 S144-04 S144-23""",
    "13": """J624258 J346551 J360518 J94192 J264176 J439750 S137-14""",
    "16": """J748804 J357119 J568693 J428791 J653348 J1264645 J294853 J632349 J503987
             S046-26 S047-23 J576024 S048-10 J671915 J1233996 J593862 J486051 J527896
             J412945 J417228 J794749 J783094 J1072321 J1203860 J752741 J370875 J271072
             J644782 J1020589 S137-11 S141-08 S142-26""",
    "17": """J844637 S045-24 S046-23 J228948 J601495 J568158 J903513 J1334900 J357164
             J611855 J860052 J996378 J1235899 J846437 J1496854 J260662 J1008456 J994254
             S138-19 J339332 S140-26 S141-24""",
    "18": """J480692 S142-06 S144-12""",
    "20": """J1133430 J903693 J1097139 J938154 J792331 J1261029 J505653 S045-16 S048-20
             J1194905 J571149 J461512 J1232103 J787912 J1309132 J978037 S144-14""",
    "21": """J935245 J357565 J323929 J474800 J318219 J536507 J487505 J460529 S143-03""",
    "22": """J315253 J127189 J620912 J258004 J111819 J659459 J290249 J189839 S041-19
             J479999 S042-23 J309400 S045-22 J182904 J303259 J649317 J198638 J396077
             J384461 J340325 J453770 J499758 J250543 J396908 J236471 J248271 J872090
             J740574 J501877 J343153 S138-03 S138-26 J503883 S140-04 S140-17 S140-20
             S141-19 S142-05 S143-24 S144-07""",
    "23": """J372711 J463600 J281963 J392757 J229604 J451276 J534033 J486604 J369081
             J561613 J466794 J286047 J686965 J509022 J574671 J550550 J659516 J159471
             J406640 J193004 J352324 J476344 J145707 J458710 J159372 J423436 J628366
             J201792 S042-01 J357662 J338424 J703245 J69400 S048-02 J541134 J223367
             J756990 J155396 J420064 J264372 J742451 J541537 J615350 J390379 J1302206
             J312819 J631508 J741630 J648080 J1253172 J1472094 J438001 J446093 J638798
             J236045 S137-02 S137-12 S137-22 S138-09 J126414 S141-14 S141-12 S141-20
             J424689 S144-06""",
    "24": """J601883 J583255 J344695 J196357 J424204 J40680 J341429 J743376 J1464908
             S139-02 S139-09 S140-24 S144-22""",
    "26": """J1183715 J727086 J1082631 J349066 J338070 J939290 J691892 J822959 J1075147
             J990148 J694928 J432895 J345323 S042-19 S042-22 J193082 J351478 J480762
             J625345 J357233 J370791 J410425 J855731 J667965 J1397296 J659518 J553469
             J1070983 J1072017 J920972 J967148 J660041 J711572 J1472093 J1429606 J661126
             S138-25 S139-13 S141-21 S141-13""",
    "27": """J730861 J709726 J314353 J411975 J496094 J585949 J929994 J490384 J483046
             J475413 J106987 J349585 J188862 J1082543 J1116605 J830842 S041-26 S045-09
             J435338 S046-02 J225693 S046-22 S048-05 S048-11 J537296 J181690 J478365
             J634461 J103427 J1105532 J668267 J930571 J570781 J292199 J375137 J727077
             J1063292 J170934 J671669 J981522 J779752 J1311408 J990144 J711281 J1223877
             J432953 J222565 J569033 J896536 J872184 S138-14 S138-18 S138-07 S139-03
             S139-15 S139-26 S141-18 S141-25 S141-07 S142-09 S144-03 J467437 S144-19
             J765504 S144-05""",
    "28": """J810092 J931007 J339328 J336077 S141-15""",
    "29": """J363205 J520624 J364896 J843459 J400194""",
    "30": """J256354 S137-13""",
    "32": """J374136 J496268 J292985 J198008 J616894 J294100 S141-05""",
    "33": """J328609 J599663 J872171 J284857 J251075 J323167 J119296 J148928 J844797
             J422027 J480168 J548111 J176553 S047-02 J255901 J935480 J917911 J255294
             J199316 J114422 J295024 J800363 J1338344 J589006 J437993 J225122 S137-21
             S140-03 S143-16 S143-09""",
    "34": """J181778 J217115 J192616 J51471 J578391 J502676 J516716 J480116 J496857
             J486031 J96254 J202886 J223967 J702869 J284732 J379752 J851595 J626917
             S041-02 S041-22 S042-14 S042-24 J262749 J262396 J198116 S045-12 S045-26
             J517894 S047-03 J347291 J238055 J182893 J683571 J287579 J257987 J569845
             J288253 J53622 J119031 J674241 J366746 J916708 J517712 J728597 J573065
             J518801 J518802 J734155 J211397 J459466 J310662 J867847 J241641 J240306
             S137-24 J125714 S138-10 S139-23 S140-16 S140-05 S140-15 S140-06 J340456
             S141-17 S142-01 S142-20 S143-21 S144-13 J354792""",
    "35": """J592979 J475959 J86202 J447661 J618341 J303254 J288431 J730779 J278359
             S046-25 J621993 J412829 J665048 J734751 J1253671 S144-01""",
    "36": """J318470 J455661 J678439 J483348""",
    "37": """J955449 J708265 J480267 J401530 J641458 J270188 J364972 J631112 J495666
             J517811 J479649 J514887 J544414 J867271 S141-16""",
    "38": """J392770 J478573 J599552 J318528 S041-06 J549815 J504087 S137-16 S137-18""",
    "39": """J623570 J463618 J376155 J107010 J398886 S142-12""",
}

# Tightly framed faces, small figures in the background or group photos.
FRAMING = {
    "J1183715": (62, 10, 78, 40),
    "J1074986": (69, 0, 100, 60),
    "J286047": (0, 0, 100, 100),
    "S044-15": (48, 0, 69, 43),
    "S046-25": (0, 0, 100, 100),
    "J916708": (31, 13, 51, 46),
    "J1235899": (47, 0, 72, 46),
    "J1464908": (42, 0, 74, 40),
    "J1472095": (38, 0, 66, 50),
    "J1476009": (24, 0, 56, 45),
    "J1615993": (38, 13, 68, 34),
    "J1496834": (32, 0, 66, 34),
    "J1496850": (41, 12, 55, 39),
    "J1223877": (15, 0, 75, 60),
    "J1095597": (18, 0, 72, 54),
    "J983022": (6, 8, 36, 64),
}


def image_for(path, box=None, pad=None, scale=None):
    with Image.open(path) as raw:
        pic = ImageOps.exif_transpose(raw).convert("RGB")
        if box:
            pic = pic.crop(tuple(round(v*d/100) for v,d in zip(box, pic.size*2)))
        pic.thumbnail((1300,1300))
        if pad is not None:
            factor = max(1, 260/min(pic.size))
            pic = pic.resize(tuple(round(d*factor) for d in pic.size), Image.Resampling.LANCZOS)
            pic = ImageOps.expand(pic, round(min(pic.size)*pad), (127,127,127))
        arr = np.asarray(pic)
        return cv.resize(arr,None,fx=scale,fy=scale,interpolation=cv.INTER_CUBIC) if scale and scale != 1 else arr


def recover():
    from analyse import face, read
    roster, ids = source()
    data = load(out / "points.json")
    for uid in ids:
        if uid in data:
            continue
        row = roster[uid]
        path = Path(row["best"])
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        assert any(r["sha256"] == digest for r in row["photoDetails"]), uid
        box = FRAMING.get(uid)
        for pad in (.18, 0, .30):
            image = image_for(path, box, pad)
            faces = face.detect(read(image)).face_landmarks
            if len(faces) == 1:
                h,w = image.shape[:2]
                pts = [[a.x*w, a.y*h, a.z*w] for a in faces[0]]
                data[uid] = dict(sha=digest, points=np.round(pts,4).tolist(), box=box, pad=pad)
                break
    (out/"points.json").write_text(json.dumps(data),encoding="utf-8")
    print("still to inspect manually", [uid for uid in ids if uid not in data])


def clip(x, a=0, b=1):
    return min(max(float(x), a), b)


def color(x):
    return bytes(np.rint(np.clip(x, 0, 255)).astype(np.uint8)).hex().upper()


def median(arr):
    return np.median(arr, axis=0)


def analyse_photo(path, item):
    rgb = image_for(path, item.get("box"), item.get("pad"), item.get("scale"))
    h, w = rgb.shape[:2]
    pts = np.array(item["points"])
    p = pts[:, :2]
    width = np.linalg.norm(pts[454] - pts[234])
    dx = (pts[263]-pts[33])
    dx /= np.linalg.norm(dx)
    dy = np.cross(np.cross(dx, pts[152]-pts[10]), dx)
    dy /= np.linalg.norm(dy)
    xy = ((pts-pts[168]) @ np.stack([dx,dy],axis=1))/width
    ix,iy = np.meshgrid(np.linspace(-1,1,7),np.linspace(-1,1,7))
    offsets = np.stack([ix.ravel(),iy.ravel()],axis=-1)

    def sample(loc, radius=.02, rank=50):
        grid = np.array(loc)[:,None,:]+offsets[None]*max(1.0,width*radius)
        samples = cv.remap(rgb,grid.astype(np.float32),None,cv.INTER_LINEAR,borderMode=cv.BORDER_REPLICATE)
        return np.percentile(samples, rank, axis=1)

    # Match the Studio colour check by sampling the same patches, with a
    # slight preference for the lit side. Suppress specular skin highlights.
    points = sample(p[[118,347,101,330,50,280,151,108,337,197,4]], .036)
    light = median(points[np.argsort(points[:,1])[4:8]])
    med = median(points)
    skin = light * .84 + med * .16
    # Draw a curved strip from the inner brow to the tail and measure
    # density in the strip. Use the same directions on both hemifaces.
    interior = [55,65,52,53,46,285,295,282,283,276]
    exterior = [107,66,105,63,70,336,296,334,293,300]
    origins = (p[interior]+p[exterior])*.5
    brow = sample(origins, .033, 16)
    dark = median(brow[np.argsort(brow[:,1])[:6]])
    rel = (skin[1]-dark[1])/max(50,skin[1])
    center = (xy[interior]+xy[exterior])*.5
    brow_x, brow_y = np.split(center.reshape(2,5,2),2,axis=2)
    inner, mid, crest, corner, outer = -brow_y.mean(axis=0).ravel()
    height = ((xy[interior]-xy[exterior])[:,1]).mean()
    thick = .055 + .45*(height-.055) + .065*(rel-.65)
    sep = abs(brow_x[1,0,0]-brow_x[0,0,0])
    # Exclude central pupils, limbal rings and bright sclera. Prefer the
    # nasal and temporal iris flanks, not the overhanging upper eyelid.
    iris = []
    for left, right, center in ((469,471,468),(474,476,473)):
        edge = p[[left,right]]
        iris.extend(sample(p[center]*.41 + .59*edge, .006, 65))
    c = median(iris)
    contrast = np.mean(c)/(np.mean(skin)+1)
    if contrast > .43 and c[2] > c[0]*.97 and c[1] > c[0]*.94:
        hue = "blue"
    elif contrast > .36 and c[1] > c[0]*.91 and c[2] > c[0]*.76:
        hue = "hazel"
    elif contrast > .38:
        hue = "honey"
    else:
        hue = "brown"

    # Sample independently below the nostrils, at the edges of the mouth,
    # on the chin and along both jaw lines.
    def strip(a,b,f,rank=32):
        return median(sample(p[a]*(1-f)+p[b]*f, .019, rank))

    lip = strip([39,269,37,267],[98,327,2,2],.4)
    side = strip([136,150,365,379],[61,61,291,291],.31)
    chin = strip([152,148,377],[17,17,17],.34)
    soul = strip([17],[199],.52)
    ends = strip([61,291,185,409],[50,280,101,330],.10)
    bottom = strip([14,317,87],[17,314,84],.52,50)
    red = (bottom[0]-bottom[1])/(bottom[0]+1) - (skin[0]-skin[1])/(skin[0]+1)
    shadow = lambda x: clip(1 - sum(x)/(sum(skin)+1))
    return dict(light=skin, ink=dark, hue=hue, lip=lip, side=side, chin=chin,
                lipShade=shadow(lip), chinShade=shadow(chin), sideShade=shadow(side),
                soul=shadow(soul), join=shadow(ends), red=red, weight=thick,
                level=mid, arch=(crest+corner-inner-outer)*.5, rise=outer-inner, space=sep)


def measurements(ids):
    entries = load(out / "points.json")
    rows = load(Path("build/QA269/Inventaire.json"))
    readings = {}
    for uid in ids:
        if uid not in entries:
            continue
        entry = entries[uid]
        meta = next(r for r in rows[uid]["photoDetails"] if r["sha256"] == entry["sha"])
        path = Path(meta["path"])
        assert hashlib.sha256(path.read_bytes()).hexdigest() == entry["sha"]
        readings[uid] = analyse_photo(path, entry)
    (out/"readings.json").write_text(json.dumps(readings,default=lambda a:a.tolist(),allow_nan=False),encoding="utf-8")
    return readings

# Preserve cool colours where eyelid shadows darken the iris. Conversely,
# reject false blue highlights reflecting off the cornea or white of the eye.
COOL = set("""
J620912 J318470 J281963 J126664 J845289 J404839 J326330 J44058 J455661
J182913 J655006 J1118495 J1075147 J76158 J193004 J408574 J106987 J505653
J53015 J563692 J423436 S045-08 S045-12 J670103 J605396 J926993 J1162012
J74857 J374326 J257987 J1293975 J417228 J981196 J250543 J390379 J248271
J465818 J724443 J446093 J487505 J637632 J642759 J1382553 J125714 S138-06
S138-12 S138-09 S139-03 S140-01 S143-08 S144-13 J765504 S144-01
""".split())
MIXED = set("""
J315253 J659089 J748804 J51471 J116648 J466794 J1259085 J196948 J381950
J607720 J579287 J1074990 S044-18 S044-11 J182904 J623325 J198638 J559327
J569845 J527896 J170646 J499758 J438001 J802857 S138-01 J339332 S139-05
S140-04 S144-18
""".split())
WARM = set("""
J1183719 J920470 J955449 J661171 J903693 J686965 J397458 J610417 J428783
J1261395 J631112 J323945 J308651 S041-13 S042-17 J520624 S048-02 J182893
J991268 J1228661 J1105532 J683571 J920585 J412945 J743381 J708454 J711999
J1070983 J611855 J1302966 J211397 J983022 S140-16 S140-07 S142-24 S142-04
S143-03 J424689 S144-22
""".split())

# Review of strong shadows, clipped channels and colour casts. This is a
# diffuse albedo estimate for the game light. The monochrome reference
# J983022 cannot establish true pigment, so retain its original game colour.
SWATCHES = {
    "J315253":"B8826C",      "J807165":"73513F",      "J1183719":"864F36",      "J920470":"673C30",
    "J1206824":"693F2C",      "J955449":"644433",      "J661171":"A06148",      "J1193405":"734934",
    "J1187640":"694131",      "J86202":"65412D",      "J291417":"623F2D",      "J686965":"8B5941",
    "J934878":"58372A",      "J413565":"825239",      "J1179195":"845339",      "J607720":"DFAF97",
    "J1497653":"63412A",      "J1070018":"B77C56",      "J76158":"CE9378",      "J883007":"976244",
    "J1074990":"E3B58F",      "J428783":"794835",      "J1291699":"CCA47A",      "J1261395":"C58A6F",
    "J308651":"BD8165",      "S041-13":"7E4B30",      "J479999":"563C2D",      "S044-16":"6E4835",
    "S047-03":"DCAB94",      "J1134199":"78503C",      "J991268":"A86840",      "J155396":"B98863",
    "J198638":"E6B595",      "J559327":"DDA282",      "J1105532":"714333",      "J683571":"633D35",
    "J374326":"D5A78D",      "J264176":"DDA289",      "J486051":"694533",      "J961937":"5B3929",
    "J412945":"98684F",      "J981196":"D1997A",      "J499758":"C18B6B",      "J743381":"D6A28D",
    "J708454":"BD8669",      "J1322006":"7C503D",      "J711999":"59392B",      "J1070983":"BA8056",
    "J611855":"694431",      "J743376":"E3A889",      "J272855":"6B3C2C",      "J395234":"804534",
    "J1253671":"B77958",      "J635927":"613D2A",      "J1429606":"855134",      "J1464908":"5E382A",
    "J1472095":"573829",      "J752741":"794633",      "J211397":"834930",      "J1225124":"925D49",
    "J983022":"C18662",      "J1382553":"CF926E",      "S138-19":"724633",      "S139-05":"BF886B",
    "S139-24":"734D36",      "S140-26":"DEA07E",      "S142-15":"573629",      "S142-12":"57352A",
    "S142-24":"623D2E",      "S142-25":"634334",      "S142-23":"613A2C",      "S142-04":"62412B",
    "S142-06":"78503A",      "S142-26":"6C4135",      "S143-05":"CF997F",      "S143-08":"B98768",
    "S144-07":"CF9D80",      "S144-22":"764A36",
}
# Two profiles unsuitable for symmetrical sampling. Artistic interpretation
# of the lit cheek and available eyebrow, not a reconstruction of hidden skin.
PROFILE = {
    "S044-15": dict(skin="D79978", iris="604634", ink="67442E", weight=104,
                    rise=2, arch=4, level=-1, rouge=1, beard=1, stache=1, whisker="67442E"),
    "J916708": dict(skin="97613E", iris="39251B", ink="271D19", weight=126,
                    rise=1, arch=3, rouge=1, beard=3, stache=3, whisker="201B19",
                    shadow=.93, soft=.89, lengthBeard=.021, join=.67, soul=.55, whiskerSpan=1.09),
}


def paint(uid, m, code):
    upper, lower = map(int, code)
    skin = np.array(m["light"])
    # Convert the local photo sample to the Studio diffuse swatch. Retain
    # individual colour differences while reducing strong colour casts.
    r,g,b = skin
    base = np.array([clip(r-10,63,240),clip(g-14,38,201),clip(b-14,29,181)])
    gray = .24*base[0]+.59*base[1]+.17*base[2]
    base = .89*base + .11*np.array([gray+37,gray-7,gray-24])
    base[0] = clip(base[0],base[1]+19,min(base[1]+84,239))
    base[2] = clip(base[2],max(base[1]-45,26),base[1]-8)
    # Choose ink and whisker pigments separately, relative to their own
    # shadowed samples. Avoid picking up the warm diffuse light twice.
    ink = np.array(m["ink"])
    def pigment(mark):
        v = clip(np.mean(mark),14,min(97, np.mean(base)*.56))
        normal = np.array([v*1.12,v*.97,v*.88])
        dark = .62*normal + .38*np.minimum(mark,normal*1.3)
        return color(np.clip(dark,[23,19,17],[114,89,68]))
    iris = dict(brown="39251B", honey="5A4029", hazel="605643", blue="516675")[m["hue"]]
    if uid in COOL:
        iris = "58676F" if m["hue"] == "brown" else "697982"
    elif uid in MIXED:
        iris = "69634D"
    elif uid in WARM:
        iris = "412A21"
    p = dict(skin=SWATCHES.get(uid,color(base)), iris=iris, ink=pigment(ink*.89),
             weight=round(clip(112+1420*(m["weight"]-.05),75,145)),
             rise=round(clip(1+162*(m["rise"]+.037),-4,6)),
             arch=round(clip(3+315*(m["arch"]-.03),-2,8)),
             level=round(clip(110*(m["level"]-.11),-4,4)),
             space=round(clip(93*(m["space"]-.194),-3,3)),
             rouge=round(clip((m["red"]-.02)*13,0,3)),
             beard=(1,2,2,3,3,3,4,4,4,4)[lower],
             stache=(1,2,2,3)[upper])
    pig = [m["lip"]] if upper > 1 else []
    if lower:
        pig.append(m["chin"])
    if lower in (2,3,4,5):
        pig.append(m["side"])
    pigment_sample = median(pig) if pig else ink
    p["whisker"] = pigment(.59*ink + .41*np.clip(pigment_sample,ink*.6,ink*1.33))
    if upper:
        lo,hi = [(0,0),(.15,.31),(.34,.72),(.72,.99)][upper]
        p["soft"] = round(lo+(hi-lo)*clip((m["lipShade"]-.10)*1.48),2)
        p["whiskerSpan"] = round(clip(.92+.045*upper+.18*(m["join"]-.28),.87,1.18),2)
    if lower:
        # Hand-graded support masks prevent strong directional lighting on
        # bare cheeks from turning into a full beard.
        deeper = lower >= 6
        contrast = m["chinShade"] if deeper else .61*m["sideShade"]+.39*m["chinShade"]
        lo,hi = [(0,0),(.13,.25),(.30,.54),(.54,.79),(.70,.94),(.86,1),(.18,.37),
                 (.37,.66),(.61,.91),(.5,.87)][lower]
        p["shadow"] = round(lo+(hi-lo)*clip((contrast-.12)/.65),2)
        length = (0,.002,.004,.011,.018,.024,.0025,.007,.014,.011)[lower]
        p["lengthBeard"] = round(length*(.86+.26*contrast),4)
        p["soul"] = round(clip((m["soul"]-.10)*1.5,.04,.90),2)
        if deeper:
            p["tuft"] = True
            p["width"] = round(clip(.85+.56*m["chinShade"]+.17*(lower>=8),.9,1.49),2)
            if lower == 9:
                p["ring"] = True
        else:
            p["basse"] = round(clip(.81-m["sideShade"],0,.76),2)
        if upper:
            link = .1 if deeper else (0,.08,.28,.53,.76,.87)[lower]
            if lower == 9:
                link = .71
            p["join"] = round(clip(link*(.54+.82*m["join"])),2)
    return {k:v for k,v in p.items() if v != 0 or k == "rouge"}


def render():
    roster, ids = source()
    seen = [uid for group in GROUPS.values() for uid in group.split()]
    assert len(set(seen)) == len(seen) == len(ids) and set(seen)==set(ids)
    annotations = {uid:code for code,group in GROUPS.items() for uid in group.split()}
    # Second pass in the four-angle gallery. A clean upper lip does not
    # imply a bare jaw. Preserve the thin collar and isolated chin patches.
    annotations.update({
        "J503991": "02", "J1375227": "06", "J550550": "33",
        "J667970": "27", "S041-01": "02", "J193004": "33",
        "J496268": "38", "S042-23": "28", "J678439": "37",
        "J1075577": "00", "J476344": "24", "S042-22": "23",
        "J667965": "27", "J553469": "36", "J711281": "28",
        "J631508": "23", "J395234": "06", "J1203860": "27",
        "J648080": "34", "J867271": "38", "J741630": "33",
        "J872184": "38", "J432953": "37",
        "S144-07": "22", "J765504": "27", "S144-23": "22",
        "S139-02": "34", "S141-14": "34", "J339332": "28",
    })
    readings = load(out/"readings.json")
    rows = {}
    for uid in ids:
        rows[uid] = PROFILE[uid] if uid in PROFILE else paint(uid, readings[uid], annotations[uid])
    rows["J503991"].update(whisker="211C1A", shadow=.51, basse=.69, lengthBeard=.006)
    rows["J315253"].update(shadow=.5, soft=.64, basse=.21)
    rows["J193004"].update(whisker="42322A", shadow=.77, soul=.55, basse=.42)
    rows["J1187640"].update(skin="573527")
    rows["J1105549"].update(skin="734C3F")
    rows["J1004301"].update(skin="694636")
    rows["J503991"].update(skin="76503E")
    # Lighting-matched retakes. Don't copy clipped highlights from flash
    # photography or the orange spill from warm backdrops into the material.
    for uid, swatch in {
        "S044-16": "49312C", "J346314": "6F5041", "S042-22": "714D3F",
        "J1075577": "653F30", "J1179195": "604637", "J349599": "7B5F43",
        "S046-21": "845744", "J79960": "81634F", "J1070018": "D59677",
        "J883007": "826352", "J94192": "B7856F", "J16306": "875F4F",
        "J486051": "51382D", "J1105532": "583A31", "J1233996": "683F34",
        "J741630": "815548", "J395234": "683E33", "J1105549": "734C3F",
        "J648080": "B57C58", "J1232103": "8E5B44",
    }.items():
        rows[uid].update(skin=swatch)
    rows["J284732"].update(whisker="221B18", ink="322420", lengthBeard=.022, shadow=.96)
    rows["J496268"].update(whisker="211818", shadow=.89, soft=.92, width=1.42)
    rows["J476344"].update(whisker="211B1B", lengthBeard=.021, shadow=.91, basse=.24)
    rows["S042-23"].update(whisker="352920", shadow=.84, width=1.47)
    rows["J678439"].update(whisker="281F1B", soft=.96, soul=.84)
    rows["J292199"].update(whisker="36231D", shadow=.82, width=1.47, soft=.71)
    rows["J667965"].update(whisker="271B18", shadow=.68, width=1.28)
    rows["J553469"].update(whisker="34231C", soft=.97, whiskerSpan=1.18)
    rows["J711281"].update(whisker="211A18", shadow=.93, width=1.49)
    rows["J872184"].update(whisker="36261D", soft=.84, width=1.45, skin="D29477")
    rows["J432953"].update(whisker="211A18", soft=.9, shadow=.68, width=1.42)
    rows["J211397"].update(lengthBeard=.024, shadow=.99, whisker="1B1517", skin="6B4030")
    rows["J752741"].update(skin="603C2D")
    rows["S139-24"].update(skin="5B4237")
    rows["J548254"].update(skin="875D48")
    rows["S144-16"].update(skin="83533F")
    rows["S142-18"].update(skin="574239")
    rows["S142-15"].update(skin="46312B")
    rows["S143-08"].update(skin="BD937E")
    rows["S139-02"].update(whisker="251D19", shadow=.93, lengthBeard=.021)
    rows["S140-24"].update(whisker="261E19", shadow=.93, soft=.82)
    rows["S141-14"].update(whisker="28221B", shadow=.87, soft=.81)
    # A bright side light on the reference must not erase the skin midtone.
    # The long beards need silhouette and cheek coverage as well as pigment.
    rows["S142-20"].update(skin="795144", rouge=0, whisker="211C1B")
    rows["S142-21"].update(skin="57392F", rouge=0)
    rows["J460529"].update(skin="98654D", whisker="34231D", soft=.76, shadow=.43)
    rows["S138-05"].update(skin="A76D50")
    rows["J665048"].update(whisker="542A1E", ink="552F23", lengthBeard=.039,
                            shadow=1, join=.86, soft=1, basse=.045)
    rows["J107010"].update(whisker="241A18", ink="36251D", lengthBeard=.019,
                            soft=1, shadow=.96, width=1.48, join=.85)
    rows["J420210"].update(skin="704A38", whisker="191617", lengthBeard=.036,
                            basse=.035, stache=2, soft=.45, whiskerSpan=1.05, join=.44)
    rows["J674241"].update(whisker="271919", ink="2D1E19", skin="AC684F")
    rows["J437993"].update(skin="B97D5B", whisker="251A18", shadow=.91, lengthBeard=.018)
    rows["S143-12"].update(skin="AF7C61", shadow=.17, beard=2, lengthBeard=.002)
    rows["S143-13"].update(skin="AB7458", shadow=.28, beard=2, lengthBeard=.003, tuft=False)
    rows["J182893"].update(skin="694A3A", whisker="221D19", shadow=.97, lengthBeard=.024)
    rows["J1293975"].update(skin="D4A083", ink="3C302A")
    rows["J225693"].update(skin="985F46", whisker="29211E", shadow=.84, width=1.28, lengthBeard=.014)
    rows["J641458"].update(skin="634331", whisker="171416", shadow=.99, soft=.95, width=1.41, lengthBeard=.016)
    rows["J917911"].update(skin="C89D7C", whisker="34251E", soft=.83)
    rows["J423436"].update(skin="DEAF8B", ink="654639", whisker="634332", soft=.69)
    rows["S138-10"].update(skin="9B715B", whisker="211C19", ink="29201B", soft=.93,
                            shadow=.98, lengthBeard=.027, join=.8)
    rows["S138-18"].update(skin="B4805C", whisker="201B1B", soft=.93, shadow=.92, width=1.42,
                            lengthBeard=.018, stache=3)
    rows["S138-09"].update(whisker="634733", shadow=.8, lengthBeard=.013, basse=.48)
    rows["J648080"].update(whisker="231B18", ink="251C17", shadow=.94, soft=.86, lengthBeard=.023)
    rows["J264176"].update(whisker="35241E", skin="D9AF99", shadow=.78, soft=.58)
    rows["S140-15"].update(whisker="352922", shadow=.7, lengthBeard=.009)
    lines = ["-- Local cosmetic study. Regenerate with scripts/portraits/study271.py.",
             "-- stylua: ignore", "return table.freeze({"]
    for uid, fields in rows.items():
        def field(value):
            if isinstance(value, float) and value < 1:
                return str(value)[1:]
            return json.dumps(value,allow_nan=False)
        pairs = ",".join(k+"="+field(v) for k,v in fields.items())
        lines.append(f'\t["{uid}"]={{{pairs}}},')
    lines.append("})")
    (out/"palette.json").write_text(json.dumps(rows,indent=2),encoding="utf-8")
    print("Painted",len(rows),"without supplied image",len(load(root/"extra.json"))-len(rows))
    return "\n".join(lines)+"\n"


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--measure", action="store_true", help="Repeat local landmark and colour sampling")
    cli.add_argument("--check", action="store_true", help="Verify existing game data without replacing it")
    args = cli.parse_args()
    if args.measure:
        acquire()
        recover()
        measurements(source()[1])
    module = render()
    if args.check:
        assert target.read_text(encoding="utf-8")==module, "Unexpected study data"
    else:
        target.write_text(module,encoding="utf-8",newline="\n")
