# encoding: UTF-8
"""Render OBJ check valve jadi PNG untuk pemeriksaan bentuk."""
import os
import math
import glob
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")

COLORS = {
    "body": (0x8A, 0x8F, 0x94), "flange_in": (0x8A, 0x8F, 0x94),
    "flange_out": (0x8A, 0x8F, 0x94), "neck": (0x8A, 0x8F, 0x94),
    "cover": (0x8A, 0x8F, 0x94), "eye": (0x8A, 0x8F, 0x94),
    "studs": (0xA8, 0xAD, 0xB3), "seat_ring": (0xB0, 0x8D, 0x57),
    "disc": (0x8A, 0x8F, 0x94), "pin": (0xC9, 0xCE, 0xD4),
    "boss": (0x8A, 0x8F, 0x94), "boss_drain": (0x8A, 0x8F, 0x94),
    "plug": (0xA8, 0xAD, 0xB3),
}

WAFER = {
    "body": (0x2F, 0x6F, 0x9F), "seat": (0x2B, 0x2B, 0x2B),
    "disc": (0xB9, 0xC0, 0xC8), "pin": (0xC9, 0xCE, 0xD4),
    "spring": (0xD4, 0xD9, 0xDE), "plug": (0xC9, 0xCE, 0xD4),
    "plug_drain": (0xC9, 0xCE, 0xD4),
}


def load_obj(path):
    verts, faces, owner = [], [], []
    gname = None
    with open(path, encoding="ascii") as fh:
        for line in fh:
            if line.startswith("g "):
                gname = line[2:].strip()
                if gname.endswith("_faces"):
                    gname = gname[:-6]
            elif line.startswith("v "):
                verts.append([float(x) for x in line[2:].split()])
            elif line.startswith("f "):
                idx = [int(x.split("/")[0]) - 1 for x in line[2:].split()]
                faces.append(idx)
                owner.append(gname)
    return np.array(verts), faces, owner


def render(path, yaw=32, pitch=18, W=360, H=400, ss=3, label=None, palette=None):
    V, F, owner = load_obj(path)
    img = Image.new("RGB", (W * ss, H * ss), (250, 249, 247))
    dr = ImageDraw.Draw(img)
    ay, ap = math.radians(yaw), math.radians(pitch)
    cy, sy = math.cos(ay), math.sin(ay)
    cp, sp = math.cos(ap), math.sin(ap)

    def xf(p):
        x, y, z = p
        x1 = x * cy - y * sy
        y1 = x * sy + y * cy
        y2 = y1 * cp - z * sp
        z2 = y1 * sp + z * cp
        return x1, z2, y2

    P = np.array([xf(p) for p in V])
    xs, ys = P[:, 0], P[:, 1]
    pad = 0.07
    sc = min((W * ss * (1 - 2 * pad)) / (xs.max() - xs.min() + 1e-9),
             (H * ss * (1 - 2 * pad)) / (ys.max() - ys.min() + 1e-9))
    ox = W * ss / 2 - (xs.min() + xs.max()) / 2 * sc
    oy = H * ss / 2 + (ys.min() + ys.max()) / 2 * sc
    light = np.array([-0.45, 0.60, -0.66])
    light = light / np.linalg.norm(light)

    tris = []
    for i, fc in enumerate(F):
        for k in range(1, len(fc) - 1):
            tris.append((fc[0], fc[k], fc[k + 1], owner[i]))
    order = sorted(range(len(tris)),
                   key=lambda t: -(P[tris[t][0]][2] + P[tris[t][1]][2] +
                                   P[tris[t][2]][2]) / 3.0)
    for t in order:
        a, b, c, gn = tris[t]
        n = np.cross(V[b] - V[a], V[c] - V[a])
        ln = np.linalg.norm(n)
        if ln < 1e-9:
            continue
        nc = np.array(xf(n / ln))
        if nc[2] >= 0.0:
            continue
        sh = 0.42 + 0.58 * max(0.0, float(np.dot(nc / (np.linalg.norm(nc) + 1e-9), light)))
        pal = palette or COLORS
        base = np.array(pal.get(gn, (128, 128, 128)), dtype=float)
        col = tuple(int(max(0, min(255, v * sh))) for v in base)
        dr.polygon([(ox + P[i][0] * sc, oy - P[i][1] * sc) for i in (a, b, c)],
                   fill=col)
    im = img.resize((W, H), Image.LANCZOS)
    d2 = ImageDraw.Draw(im)
    if label:
        d2.text((8, 6), label, fill=(60, 60, 60))
    return im


if __name__ == "__main__":
    files = sorted(glob.glob(os.path.join(OUT, "check_dn*.obj")),
                   key=lambda p: int("".join(c for c in os.path.basename(p) if c.isdigit())))
    if not files:
        raise SystemExit("tidak ada obj")
    cols = min(4, len(files))
    rows = (len(files) + cols - 1) // cols
    sheet = Image.new("RGB", (360 * cols, 400 * rows), (250, 249, 247))
    for i, f in enumerate(files):
        dn = "".join(c for c in os.path.basename(f) if c.isdigit())
        sheet.paste(render(f, label="DN" + dn), ((i % cols) * 360, (i // cols) * 400))
    out = os.path.join(OUT, "preview_all.png")
    sheet.save(out)
    print(out, sheet.size)
