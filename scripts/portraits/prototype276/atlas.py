"""Project the anatomical scalp fade into the original head UVs, before packing the test atlas."""

import base64
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter


def bake(tex, skin):
    w, h = 512, 1024
    atlas = tex.crop((1280, 336, 2048, 1936))
    atlas.paste(tex.crop((540, 45, 1020, 200)), (30, 1434))
    atlas.paste((72, 38, 33), (620, 1474, 680, 1534))
    atlas.paste((143, 89, 80), (700, 1474, 760, 1534))
    rgb = np.asarray(atlas.resize((w, h), Image.Resampling.LANCZOS), dtype=float)
    raw = base64.b64decode(Path(skin).read_text().split('"')[1])
    nv, nt = np.frombuffer(raw, "<u2", 2)
    vt = np.frombuffer(
        raw, np.dtype([("co", "<i2", 6), ("uv", "<u2", 2), ("color", "u1", 3)]), nv, 4
    )
    tris = np.frombuffer(raw, "<u2", nt * 3, 4 + 19 * int(nv)).reshape(-1, 3)
    uv = vt["uv"].astype(float) / 65535 * [w, h]
    pigment = np.clip(1.0 - vt["color"][:, 0].astype(float) / 239, 0, 1)
    fade = np.zeros((h, w))
    for ids in tris:
        if pigment[ids].max() < 0.01:
            continue
        a, b, c = uv[ids]
        # Never stretch across an island used for the mouth interior.
        if np.max(np.ptp(uv[ids], axis=0)) > 100:
            continue
        x, y = np.floor(np.min(uv[ids], axis=0)).astype(int)
        X, Y = np.ceil(np.max(uv[ids], axis=0)).astype(int)
        if X <= x or Y <= y:
            continue
        i, j = np.mgrid[y:Y, x:X]
        s, t = j + 0.5 - a[0], i + 0.5 - a[1]
        d, e = b - a, c - a
        det = d[0] * e[1] - d[1] * e[0]
        if abs(det) < 0.001:
            continue
        u, v = (s * e[1] - t * e[0]) / det, (t * d[0] - s * d[1]) / det
        inside = (u >= 0) & (v >= 0) & (u + v <= 1)
        alpha, beta, gamma = pigment[ids]
        patch = fade[y:Y, x:X]
        patch[inside] = (alpha + (beta - alpha) * u + (gamma - alpha) * v)[inside]
    mask = (
        np.array(
            Image.fromarray((255 * fade).astype("uint8")).filter(ImageFilter.GaussianBlur(0.9))
        )
        / 255.0
    )
    rnd = np.random.default_rng(276)
    mask = np.clip(mask + rnd.normal(0, 0.12, (h, w)) * mask**0.7, 0, 0.92)
    rgb = rgb * np.array([0.907, 0.825, 0.779]) * (1.0 - mask[..., None])
    return np.uint8(np.clip(rgb, 0, 255)).tobytes()
