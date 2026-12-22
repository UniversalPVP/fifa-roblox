"""Adapt all of Soccer 05 to the custom PLEIN AXE skeleton. See SOCCER_05.md.
Only local pose controls for this rig are included. No raw skeleton, mesh,
absolute actor path or FBX. Run from the repository root with the licensed ZIP.
"""
import base64
import sys
import hashlib
from pathlib import Path
import tempfile
import zipfile

import numpy as np
import ufbx
from rohr_soccer import ARCHIVE, read_points, unit


def convert(p):
    hips = p['Hips']
    spine = unit(p['Neck'] - hips)
    across = (0.61 * unit(p['RightArm'] - p['LeftArm'])
              + 0.39 * unit(p['RightThigh'] - p['LeftThigh']))
    # Remove the scene translation. Keep relative steps for isolated previews.
    stride = hips - hips[0] * [1, 0, 1]
    result = [unit(across - spine * (across * spine).sum(axis=1, keepdims=True)),
              spine, unit(p['HeadTip'] - p['Head']), stride * 1.94]
    for side in ('Left', 'Right'):
        elbow, wrist = p[side+'ForeArm'], p[side+'Hand']
        hip, knee, ankle, toe = [p[side+k] for k in ('Thigh','Shin','Foot','Toe')]
        result.extend([unit(p[side+'Arm'] - elbow), unit(elbow - wrist),
                       unit(wrist - p[side+'Finger3Proximal']),
                       unit(knee - hip), unit(ankle - knee), unit(toe - ankle)])
    values = np.hstack(result)
    values[:,9:12] *= 0.0625
    assert np.abs(values).max() < 1.99
    # Signed Q14, relative hip in Q10 studs. Each record is 16 triplets.
    return np.rint(values * 16384).astype('<i2').tobytes()


def duration(path):
    s = ufbx.load_file(str(path), ignore_geometry=True, load_external_files=False)
    stacks = list(s.anim_stacks)
    return round(stacks[0].time_end * 60)


def build(archive, root):
    if hashlib.sha256(archive.read_bytes()).hexdigest() != ARCHIVE:
        raise ValueError('Check the licence and the skeleton before replacing Soccer 05.')
    with zipfile.ZipFile(archive) as source, tempfile.TemporaryDirectory() as tmp:
        names = sorted(n for n in source.namelist()
                       if n.startswith('mocap/Rokoko_Default/') and n.endswith('.fbx'))
        assert len(names) == 21
        for index, name in enumerate(names, 1):
            assert int(Path(name).name[:2]) == index
            path = Path(tmp) / 'source.fbx'
            path.write_bytes(source.read(name))
            n = duration(path)
            frames = convert(read_points(path, 1, n))
            assert len(frames) == n * 96
            data = base64.b64encode(frames).decode('ascii')
            prefix = 'shared' if 4 <= index <= 6 else 'server'
            dest = root / prefix / 'SoccerPoses' / ('Take%02d.luau' % index)
            dest.parent.mkdir(parents=True, exist_ok=True)
            out = ('-- Generated for PLEIN AXE by scripts/mocap/pack.py. See ASSET_LICENSES.md.\n'
                   f'-- Anderson Rohr, {Path(name).stem}, source frames 1 to {n}.\n'
                   f'return "{data}"\n')
            dest.write_text(out, encoding='ascii', newline='\n')
            print(index, n, len(frames), flush=True)


if __name__ == '__main__':
    build(Path(sys.argv[1]), Path(sys.argv[2]) if len(sys.argv)>2 else Path('src'))
