"""FBX extraction for scripts/mocap/pack.py (numpy and ufbx 0.0.5)."""
import numpy as np
import ufbx

ARCHIVE = '1a26159823911a0b509cee8b82e1f9916714dcf0dc71e90139ece7fc99792c44'


def read_points(source, start, end):
    scene = ufbx.load_file(str(source), ignore_geometry=True, load_external_files=False)
    nodes = list(scene.nodes)
    settings = scene.settings
    stacks = list(scene.anim_stacks)
    assert len(stacks) == 1 and abs(settings.frames_per_second - 60) < 1e-6
    assert abs(settings.unit_meters - 0.01) < 1e-6 and end <= round(60 * stacks[0].time_end)
    assert tuple(map(int, settings.axes)) == (0, 2, 4)
    indices = {n.name: i for i, n in enumerate(nodes)}
    parents = [n.parent.typed_id if n.parent else -1 for n in nodes]
    for i, parent in enumerate(parents):
        assert parent < i
    anim = stacks[0].anim
    xyz = []
    for frame in range(start, end + 1):
        world = np.empty((len(nodes), 4, 4))
        for i, node in enumerate(nodes):
            tr = node.evaluate_transform(anim, frame / 60)
            x, y, z, w = tr.rotation
            mat = world[i]
            mat[:3, :3] = np.array([
                [1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
                [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
                [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)],
            ]) * tr.scale
            mat[:3, 3] = tr.translation
            mat[3] = (0, 0, 0, 1)
            if parents[i] >= 0:
                world[i] = world[parents[i]] @ mat
        xyz.append(world[:, :3, 3].copy())
    # Rokoko faces +Z. In our player's local frame +X is right, -Z is forward.
    points = np.array(xyz) * (-0.01, 0.01, -0.01)
    assert np.isfinite(points).all()
    return {name: points[:, i] for name, i in indices.items()}


def unit(v):
    lengths = np.linalg.norm(v, axis=1, keepdims=True)
    assert lengths.min() > 0.0001
    return v / lengths
