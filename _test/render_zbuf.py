# encoding: UTF-8
"""Render OBJ dengan z-buffer (bukan painter's algorithm).

Dipakai untuk pratinjau; render_check.py masih berguna untuk sheet cepat,
tapi z-buffer tidak menghasilkan garis palsu di permukaan yang tertutup.
"""
import math
import numpy as np
from PIL import Image, ImageDraw

import render_check as R


def render_zbuf(path, yaw=35, pitch=18, W=380, H=400, ss=2, label=None,
                palette=None, bg=(250, 249, 247)):
    V, F, owner = R.load_obj(path)
    Wp, Hp = W * ss, H * ss
    ay, ap = math.radians(yaw), math.radians(pitch)
    cy, sy = math.cos(ay), math.sin(ay)
    cp, sp = math.cos(ap), math.sin(ap)

    x1 = V[:, 0] * cy - V[:, 1] * sy
    y1 = V[:, 0] * sy + V[:, 1] * cy
    P = np.stack([x1, y1 * sp + V[:, 2] * cp, y1 * cp - V[:, 2] * sp], axis=1)

    xs, ys = P[:, 0], P[:, 1]
    pad = 0.08
    sc = min(Wp * (1 - 2 * pad) / (xs.max() - xs.min() + 1e-9),
             Hp * (1 - 2 * pad) / (ys.max() - ys.min() + 1e-9))
    ox = Wp / 2 - (xs.min() + xs.max()) / 2 * sc
    oy = Hp / 2 + (ys.min() + ys.max()) / 2 * sc
    sx = ox + P[:, 0] * sc
    sy = oy - P[:, 1] * sc
    depth = P[:, 2]

    img = np.zeros((Hp, Wp, 3), dtype=np.float64)
    img[:, :] = bg
    zbuf = np.full((Hp, Wp), 1e18)

    light = np.array([-0.45, 0.60, -0.66])
    light = light / np.linalg.norm(light)
    pal = palette or R.COLORS

    for i, fc in enumerate(F):
        base = np.array(pal.get(owner[i], (128, 128, 128)), dtype=float)
        for k in range(1, len(fc) - 1):
            a, b, c = fc[0], fc[k], fc[k + 1]
            n = np.cross(V[b] - V[a], V[c] - V[a])
            ln = np.linalg.norm(n)
            if ln < 1e-9:
                continue
            n = n / ln
            sh = 0.40 + 0.60 * max(0.0, float(np.dot(n, light)))
            col = np.clip(base * sh, 0, 255)

            X = np.array([sx[a], sx[b], sx[c]])
            Y = np.array([sy[a], sy[b], sy[c]])
            Z = np.array([depth[a], depth[b], depth[c]])
            x0 = max(int(math.floor(X.min())), 0)
            x1_ = min(int(math.ceil(X.max())), Wp - 1)
            y0 = max(int(math.floor(Y.min())), 0)
            y1_ = min(int(math.ceil(Y.max())), Hp - 1)
            if x1_ < x0 or y1_ < y0:
                continue
            gx, gy = np.meshgrid(np.arange(x0, x1_ + 1) + 0.5,
                                 np.arange(y0, y1_ + 1) + 0.5)
            d = (Y[1] - Y[2]) * (X[0] - X[2]) + (X[2] - X[1]) * (Y[0] - Y[2])
            if abs(d) < 1e-12:
                continue
            w0 = ((Y[1] - Y[2]) * (gx - X[2]) + (X[2] - X[1]) * (gy - Y[2])) / d
            w1 = ((Y[2] - Y[0]) * (gx - X[2]) + (X[0] - X[2]) * (gy - Y[2])) / d
            w2 = 1.0 - w0 - w1
            inside = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
            if not inside.any():
                continue
            zz = w0 * Z[0] + w1 * Z[1] + w2 * Z[2]
            sub = zbuf[y0:y1_ + 1, x0:x1_ + 1]
            hit = inside & (zz < sub)
            if not hit.any():
                continue
            sub[hit] = zz[hit]
            img[y0:y1_ + 1, x0:x1_ + 1][hit] = col

    im = Image.fromarray(img.astype(np.uint8)).resize((W, H), Image.LANCZOS)
    if label:
        ImageDraw.Draw(im).text((8, 6), label, fill=(60, 60, 60))
    return im
