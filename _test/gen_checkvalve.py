# encoding: UTF-8
"""Generator swing check valve Mueller (ANSI B16.1 Class 125), mesh murni.

Data tabel: Mueller Form 12855 Rev 01/18, halaman 2, kolom inci (mm).
Geometri luar mengikuti tabel; geometri dalam adalah aproksimasi yang
dikalibrasi dari potongan melintang + berat katalog.
"""
import math
import os
import json
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import plate

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
os.makedirs(OUT, exist_ok=True)
TAU = 2.0 * math.pi

# dn: inch, D (atas), E (bawah), ff, G, H (OD flange), J (BCD), K (bore),
#     n (jumlah baut), hl (dia lubang), wt (kg katalog)
SIZES = {
    50:  dict(inch="2",     D=150, E=76,  ff=203, G=15, H=152, J=120, K=50,  n=4,  hl=19, wt=12.7, wall=11.97),
    65:  dict(inch="2.1/2", D=160, E=89,  ff=216, G=17, H=177, J=139, K=65,  n=4,  hl=19, wt=17.7, wall=11.97),
    80:  dict(inch="3",     D=187, E=95,  ff=242, G=19, H=190, J=152, K=80,  n=4,  hl=19, wt=22.7, wall=13.29),
    100: dict(inch="4",     D=203, E=114, ff=292, G=23, H=228, J=190, K=100, n=8,  hl=19, wt=34.0, wall=12.06),
    150: dict(inch="6",     D=269, E=139, ff=355, G=25, H=279, J=241, K=150, n=8,  hl=22, wt=86.6, wall=49.44),
    200: dict(inch="8",     D=314, E=171, ff=495, G=28, H=342, J=298, K=200, n=8,  hl=22, wt=123.4, wall=21.19),
    250: dict(inch="10",    D=373, E=203, ff=622, G=30, H=406, J=361, K=250, n=12, hl=25, wt=197.8, wall=22.28),
    300: dict(inch="12",    D=442, E=241, ff=701, G=31, H=482, J=431, K=300, n=12, hl=25, wt=297.6, wall=23.33),
    350: dict(inch="14",    D=531, E=266, ff=790, G=34, H=533, J=476, K=350, n=12, hl=28, wt=436.4, wall=37.86),
    400: dict(inch="16",    D=590, E=298, ff=917, G=36, H=596, J=539, K=400, n=16, hl=28, wt=586.9, wall=39.59),
}

IRON = (0x8A, 0x8F, 0x94)
BRONZE = (0xB0, 0x8D, 0x57)
RUBBER = (0x2B, 0x2B, 0x2B)
STEEL = (0xC9, 0xCE, 0xD4)
ZINC = (0xA8, 0xAD, 0xB3)

# Flange PN10 (EN 1092-1 / DIN 2501-1). DN50-DN300 dari Fluid-Tec
# Flanges Master Catalog hal. 33 (data katalog). DN350/400 tidak ada di
# katalog; dipakai nilai standar EN 1092-1, ditandai src='std'.
PN10 = {
    50:  dict(od=165, bcd=125, n=4,  hole=18, thick=18, src='cat'),
    65:  dict(od=185, bcd=145, n=4,  hole=18, thick=18, src='cat'),
    80:  dict(od=200, bcd=160, n=8,  hole=18, thick=20, src='cat'),
    100: dict(od=220, bcd=180, n=8,  hole=18, thick=20, src='cat'),
    150: dict(od=285, bcd=240, n=8,  hole=22, thick=22, src='cat'),
    200: dict(od=340, bcd=295, n=8,  hole=22, thick=24, src='cat'),
    250: dict(od=395, bcd=350, n=12, hole=22, thick=26, src='cat'),
    300: dict(od=445, bcd=400, n=12, hole=22, thick=26, src='cat'),
    350: dict(od=505, bcd=460, n=16, hole=22, thick=26, src='std'),
    400: dict(od=565, bcd=515, n=16, hole=26, thick=26, src='std')
}

DENS = dict(iron=7.20, bronze=8.80, rubber=1.20, steel=7.85)


class Mesh:
    def __init__(self):
        self.v = []
        self.f = []
        self.groups = []

    def add(self, verts, faces, name, color, dens):
        if not verts:
            return
        base = len(self.v)
        self.v.extend([tuple(map(float, p)) for p in verts])
        self.f.extend([[i + base for i in fc] for fc in faces])
        self.groups.append(dict(name=name, start=base, nv=len(verts),
                                nf=len(faces), color=color, dens=dens))

    def bbox(self):
        lo = [1e12] * 3
        hi = [-1e12] * 3
        for p in self.v:
            for i in range(3):
                lo[i] = min(lo[i], p[i])
                hi[i] = max(hi[i], p[i])
        return lo, hi


def signed_area(pts):
    a = 0.0
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        a += pts[i][0] * pts[j][1] - pts[j][0] * pts[i][1]
    return a / 2.0


def _vol(verts, faces):
    v = 0.0
    for fc in faces:
        for k in range(1, len(fc) - 1):
            a, b, c = verts[fc[0]], verts[fc[k]], verts[fc[k + 1]]
            v += (a[0] * (b[1] * c[2] - b[2] * c[1]) -
                  a[1] * (b[0] * c[2] - b[2] * c[0]) +
                  a[2] * (b[0] * c[1] - b[1] * c[0])) / 6.0
    return v


def _outward(verts, faces):
    return [fc[::-1] for fc in faces] if _vol(verts, faces) < 0.0 else faces


def _pt(t, rr, th, axis):
    c, s = math.cos(th), math.sin(th)
    if axis == "Z":
        return (rr * c, rr * s, t)
    if axis == "Y":
        return (rr * c, t, rr * s)
    return (t, rr * c, rr * s)


def revolve(profile, seg, axis="X"):
    p = list(profile)
    if signed_area(p) < 0:
        p = p[::-1]
    n = len(p)
    verts = []
    for (r, t) in p:
        for j in range(seg):
            verts.append(_pt(t, r, TAU * j / seg, axis))
    faces = []
    for i in range(n):
        i2 = (i + 1) % n
        for j in range(seg):
            j2 = (j + 1) % seg
            faces.append([i * seg + j, i2 * seg + j, i2 * seg + j2, i * seg + j2])
    return verts, _outward(verts, faces)


def cylinder(r, a0, a1, seg, axis="Z", center=(0.0, 0.0, 0.0)):
    if r <= 0.0:
        return [], []
    verts = [_pt(a0, 0.0, 0.0, axis)]
    verts += [_pt(a0, r, TAU * j / seg, axis) for j in range(seg)]
    verts.append(_pt(a1, 0.0, 0.0, axis))
    verts += [_pt(a1, r, TAU * j / seg, axis) for j in range(seg)]
    cb, ct = 0, 1 + seg
    rb = lambda j: 1 + (j % seg)
    rt = lambda j: 1 + seg + 1 + (j % seg)
    faces = []
    for j in range(seg):
        j2 = (j + 1) % seg
        faces.append([cb, rb(j2), rb(j)])
        faces.append([ct, rt(j), rt(j2)])
        faces.append([rb(j), rb(j2), rt(j2), rt(j)])
    cx, cy, cz = center
    verts = [(x + cx, y + cy, z + cz) for (x, y, z) in verts]
    return verts, _outward(verts, faces)


def frustum(r0, r1, a0, a1, seg, axis="Z", center=(0.0, 0.0, 0.0)):
    verts = [_pt(a0, 0.0, 0.0, axis)]
    verts += [_pt(a0, r0, TAU * j / seg, axis) for j in range(seg)]
    verts.append(_pt(a1, 0.0, 0.0, axis))
    verts += [_pt(a1, r1, TAU * j / seg, axis) for j in range(seg)]
    cb, ct = 0, 1 + seg
    rb = lambda j: 1 + (j % seg)
    rt = lambda j: 1 + seg + 1 + (j % seg)
    faces = []
    for j in range(seg):
        j2 = (j + 1) % seg
        faces.append([cb, rb(j2), rb(j)])
        faces.append([ct, rt(j), rt(j2)])
        faces.append([rb(j), rb(j2), rt(j2), rt(j)])
    cx, cy, cz = center
    verts = [(x + cx, y + cy, z + cz) for (x, y, z) in verts]
    return verts, _outward(verts, faces)


def box(cx, cy, cz, sx, sy, sz):
    hx, hy, hz = sx / 2.0, sy / 2.0, sz / 2.0
    v = [(cx - hx, cy - hy, cz - hz), (cx + hx, cy - hy, cz - hz),
         (cx + hx, cy + hy, cz - hz), (cx - hx, cy + hy, cz - hz),
         (cx - hx, cy - hy, cz + hz), (cx + hx, cy - hy, cz + hz),
         (cx + hx, cy + hy, cz + hz), (cx - hx, cy + hy, cz + hz)]
    f = [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4],
         [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
    return v, _outward(v, f)


def rot_z(verts, deg):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return [(x * c - y * s, x * s + y * c, z) for (x, y, z) in verts]


def rot_y(verts, deg):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return [(x * c + z * s, y, -x * s + z * c) for (x, y, z) in verts]


def move(verts, dx=0.0, dy=0.0, dz=0.0):
    return [(x + dx, y + dy, z + dz) for (x, y, z) in verts]


def merge(parts):
    V, F = [], []
    for v, f in parts:
        b = len(V)
        V.extend(v)
        F.extend([[i + b for i in fc] for fc in f])
    return V, F


# ---------------------------------------------------------------- parameter
def wall_thickness(dn):
    """Tebal dinding body (mm) - hasil kalibrasi berat katalog."""
    return 6.0 + 0.085 * dn


def build(dn, wall=None, std='ansi'):
    p = SIZES[int(dn)]
    D = float(p["D"])
    E = float(p["E"])
    ff = float(p["ff"])
    G = float(p["G"])
    H = float(p["H"])
    J = float(p["J"])
    K = float(p["K"])
    nh = int(p["n"])
    hl = float(p["hl"])
    wt = float(p["wt"])

    if std == 'pn10':
        fl = PN10[int(dn)]
    else:
        fl = dict(od=H, bcd=J, n=nh, hole=hl, thick=G, src='cat')
    f_od = float(fl['od'])
    f_bcd = float(fl['bcd'])
    f_n = int(fl['n'])
    f_hole = float(fl['hole'])
    f_t = float(fl['thick'])

    R = H / 2.0                # radius globe (dasar) = radius flange
    Rf = R
    Ez = E / R                 # skala Z bodi supaya dasar globe = -E
    rk = K / 2.0
    t = float(wall if wall is not None else p["wall"])
    R_in = R - t

    plate_t = f_t + 1.0
    bx0 = -ff / 2.0 + plate_t - 1.0
    bx1 = ff / 2.0 - plate_t + 1.0
    xc = -0.02 * ff                  # pusat globe
    xc_in = xc - 0.055 * ff          # pusat rongga dalam (digeser ke inlet)
    x_seat = -0.20 * ff              # muka dudukan, 0,30 ff dari muka inlet

    r_hub = min(0.80 * R, rk + 1.6 * t)
    alpha = math.asin(min(0.999, r_hub / R))
    cos_a = math.cos(alpha)

    m = Mesh()

    # ---------------------------------------------------------- body (shell)
    prof = []
    prof.append((r_hub, bx0))
    x_globe_in = xc - R * cos_a
    prof.append((r_hub, x_globe_in))
    arc_n = 24
    for i in range(1, arc_n):
        ph = (math.pi - alpha) - (math.pi - 2 * alpha) * i / arc_n
        prof.append((R * math.sin(ph), xc + R * math.cos(ph)))
    x_globe_out = xc + R * cos_a
    prof.append((r_hub, x_globe_out))
    prof.append((r_hub, bx1))
    # muka outlet
    prof.append((rk + 0.2, bx1))
    # rongga: bore keluar -> arc bola dalam -> bahu dudukan
    rbore = rk + 0.2
    x_out_bore = xc_in + math.sqrt(max(0.0, R_in ** 2 - rbore ** 2))
    prof.append((rbore, x_out_bore))
    phi_out = math.asin(min(1.0, rbore / R_in))
    phi_seat = math.acos(max(-1.0, min(1.0, (x_seat - xc_in) / R_in)))
    if phi_seat <= phi_out:
        raise RuntimeError("seat di luar rongga DN%d" % dn)
    for i in range(1, arc_n):
        ph = phi_out + (phi_seat - phi_out) * i / arc_n
        prof.append((R_in * math.sin(ph), xc_in + R_in * math.cos(ph)))
    cav_seat = R_in * math.sin(phi_seat)
    prof.append((cav_seat, x_seat))
    prof.append((rbore, x_seat))
    prof.append((rbore, bx0))
    v, f = revolve(prof, 32 if dn >= 250 else 28, "X")
    v = [(x, y, z * Ez) for (x, y, z) in v]
    m.add(v, f, "body", IRON, DENS["iron"])

    # ---------------------------------------------------------- flange plate
    seg_out, seg_in, seg_h = 56, 56, 12
    for name, x0, x1 in (("flange_in", -ff / 2.0, -ff / 2.0 + plate_t),
                         ("flange_out", ff / 2.0 - plate_t, ff / 2.0)):
        v, f = plate.plate_solid(x0, x1, f_od / 2.0, rk, f_bcd / 2.0,
                                 f_hole / 2.0, f_n, seg_out, seg_in, seg_h)
        m.add(v, f, name, IRON, DENS["iron"])

    # ---------------------------------------------------------- neck + cover
    sd = 8.0 if dn <= 100 else (10.0 if dn <= 250 else 12.0)
    n_stud = 4 if dn <= 200 else 8
    nut_h = 1.6 * sd
    z_joint = R + 0.42 * (D - R)
    eye_ro = 0.05 * K + 10.0
    z_ctop = D - 2.0 * eye_ro
    c_t = z_ctop - z_joint
    r_cover = 0.62 * R
    r_neck = 0.55 * R
    r_neck_in = r_neck - max(6.0, 0.06 * K)
    fl_t = 0.05 * K
    z_nbot = 0.78 * R
    r_stud = r_neck + 0.9 * sd
    r_fl = max(r_cover, r_stud + 1.6 * sd) + 0.01 * K
    z_ear = z_joint + 0.55 * c_t

    prof = [(r_neck_in, z_nbot), (r_neck, z_nbot),
            (r_neck, z_joint - fl_t), (r_fl, z_joint - fl_t),
            (r_fl, z_joint), (r_neck_in, z_joint)]
    v, f = revolve(prof, 32, "Z")
    v = move(v, xc, 0.0, 0.0)
    m.add(v, f, "neck", IRON, DENS["iron"])

    prof = [(0.0, z_joint), (r_cover, z_joint),
            (r_cover, z_joint + 0.50 * c_t),
            (0.60 * r_cover, z_joint + 0.55 * c_t),
            (0.0, z_ctop)]
    v, f = revolve(prof, 32, "Z")
    v = move(v, xc, 0.0, 0.0)
    cover_parts = [(v, f)]

    # lifting eye (torus sumbu Y + dudukan)
    major = 0.65 * eye_ro
    minor = 0.35 * eye_ro
    prof = [(major + minor * math.cos(TAU * i / 12),
             minor * math.sin(TAU * i / 12)) for i in range(12)]
    v, f = revolve(prof, 16, "Y")
    v = move(v, xc, 0.0, z_ctop + eye_ro)
    eye_parts = [(v, f)]
    eye_parts.append(cylinder(0.55 * eye_ro, z_ctop - 1.0, z_ctop + 0.7 * eye_ro,
                              16, "Z", (xc, 0.0, 0.0)))
    v, f = merge(eye_parts)
    m.add(v, f, "eye", IRON, DENS["iron"])

    # kuping cover + stud + mur
    stud_parts = []
    for i in range(n_stud):
        a = TAU * i / n_stud + math.pi / n_stud
        px = xc + r_stud * math.cos(a)
        py = r_stud * math.sin(a)
        cover_parts.append(cylinder(1.55 * sd, z_joint, z_ear, 12, "Z",
                                    (px, py, 0.0)))
        z1 = z_ear + nut_h + 2.0
        stud_parts.append(cylinder(sd * 0.55, z_joint - fl_t - 0.5, z1, 10, "Z",
                                   (px, py, 0.0)))
        stud_parts.append(cylinder(sd * 1.05, z_ear, z_ear + nut_h, 6, "Z",
                                   (px, py, 0.0)))
        stud_parts.append(cylinder(sd * 1.05, z_joint - fl_t - nut_h - 0.5,
                                   z_joint - fl_t - 0.5, 6, "Z", (px, py, 0.0)))
    v, f = merge(cover_parts)
    m.add(v, f, "cover", IRON, DENS["iron"])
    v, f = merge(stud_parts)
    m.add(v, f, "studs", ZINC, DENS["steel"])

    # ---------------------------------------------------------- seat + disc
    ring_t = 0.10 * rk + 2.0
    cav1 = math.sqrt(max(0.0, R_in ** 2 - (x_seat + ring_t - xc_in) ** 2))
    r_ring = min(rk + 0.13 * K, 0.95 * max(cav1, rk + 1.0))
    prof = [(rk, x_seat), (r_ring, x_seat),
            (r_ring, x_seat + 0.65 * ring_t), (rk, x_seat + ring_t)]
    v, f = revolve(prof, 32, "X")
    m.add(v, f, "seat_ring", BRONZE, DENS["bronze"])

    r_d = 1.02 * rk
    t_d = 0.18 * rk
    tilt = 15.0
    x_d = x_seat + ring_t + t_d / 2.0 * math.cos(math.radians(tilt)) + 0.6

    disc_parts = []
    disc_parts.append(cylinder(r_d, -t_d / 2.0, t_d / 2.0, 32, "X"))
    # karet dudukan disc di muka hulu
    prof = [(0.72 * r_d, -t_d / 2.0 - 3.0), (0.97 * r_d, -t_d / 2.0 - 3.0),
            (0.97 * r_d, -t_d / 2.0), (0.72 * r_d, -t_d / 2.0)]
    disc_parts.append(revolve(prof, 32, "X"))
    arm_len = 0.14 * K
    disc_parts.append(box(0.0, 0.0, (r_d + arm_len) / 2.0,
                          t_d * 1.25, 0.18 * K, r_d + arm_len))
    v, f = merge(disc_parts)
    v = rot_y(v, -tilt)
    v = move(v, x_d, 0.0, 0.0)
    m.add(v, f, "disc", IRON, DENS["iron"])

    # ---------------------------------------------------------- hinge pin
    arm_top = r_d + arm_len
    x_p = x_d - arm_top * math.sin(math.radians(tilt))
    z_p = arm_top * math.cos(math.radians(tilt))
    y_cav = max(math.sqrt(max(0.0, R_in ** 2 - (x_p - xc_in) ** 2 - z_p ** 2)), 0.25 * K)
    v, f = cylinder(0.045 * K + 2.0, -y_cav, y_cav, 16, "Y", (x_p, 0.0, z_p))
    m.add(v, f, "pin", STEEL, DENS["steel"])

    # ---------------------------------------------------------- bosses
    boss_parts = []
    bx = -0.06 * ff
    bz = 0.12 * R
    for sgn in (-1.0, 1.0):
        ys = math.sqrt(max(0.0, R ** 2 - (bx - xc) ** 2 - bz ** 2))
        boss_parts.append(cylinder(0.10 * K + 4.0, sgn * 0.72 * ys,
                                   sgn * min(ys + 0.045 * K, R - 0.5), 16, "Y",
                                   (bx, 0.0, bz)))
    m.add(*merge(boss_parts), "boss", IRON, DENS["iron"])

    # drain boss + plug di bawah inlet
    dx = -0.30 * ff
    dz = -math.sqrt(max(0.0, R ** 2 - (dx - xc) ** 2))
    v, f = cylinder(0.08 * K + 4.0, dz + 0.02 * K, dz - 0.05 * K, 16, "Z",
                    (dx, 0.0, 0.0))
    m.add(v, f, "boss_drain", IRON, DENS["iron"])
    v, f = cylinder(0.055 * K + 2.0, dz - 0.05 * K, dz - 0.11 * K, 6, "Z",
                    (dx, 0.0, 0.0))
    m.add(v, f, "plug", ZINC, DENS["steel"])

    # ---------------------------------------------------------- volume/mass
    vol = 0.0
    mass = 0.0
    for g in m.groups:
        sv = m.v[g["start"]:g["start"] + g["nv"]]
        sf = [[i - g["start"] for i in fc] for fc in m.f
              if g["start"] <= fc[0] < g["start"] + g["nv"]]
        gv = abs(_vol(sv, sf))
        g["vol"] = gv
        g["mass"] = gv / 1000.0 * g["dens"] / 1000.0
        vol += gv
        mass += g["mass"]

    lo, hi = m.bbox()
    return dict(dn=int(dn), std=std, verts=m.v, faces=m.f, groups=m.groups,
                volume=vol, mass=mass, bbox=[lo, hi], meta=p,
                flange=dict(od=f_od, bcd=f_bcd, n=f_n, hole=f_hole,
                            thick=f_t, src=fl['src']),
                params=dict(R=R, t=t, ff=ff, x_seat=x_seat, x_d=x_d,
                            x_p=x_p, z_p=z_p, r_d=r_d, tilt=tilt,
                            z_joint=z_joint, z_ctop=z_ctop, wt=wt))


def write_obj(data, path, tag):
    with open(path, "w", encoding="ascii") as fh:
        fh.write("# Chiisa Check Valve %s\n" % tag)
        for v in data["verts"]:
            fh.write("v %.4f %.4f %.4f\n" % v)
        gname = None
        for fc in data["faces"]:
            for g in data["groups"]:
                pass
        owner = {}
        for g in data["groups"]:
            for i in range(g["start"], g["start"] + g["nv"]):
                owner[i] = g["name"]
        last = None
        for fc in data["faces"]:
            n = owner.get(fc[0], "x")
            if n != last:
                fh.write("g %s_faces\n" % n)
                last = n
            fh.write("f %s\n" % " ".join(str(i + 1) for i in fc))


if __name__ == "__main__":
    dns = [int(a) for a in sys.argv[1:]] or [200]
    for dn in dns:
        for std in ('ansi', 'pn10'):
            d = build(dn, std=std)
            lo, hi = d["bbox"]
            p = d["meta"]
            fl = d["flange"]
            print("DN%d %s (%s\")" % (dn, std.upper(), p["inch"]))
            print("  bbox  X %.1f..%.1f (%.1f, ff %.1f)" % (lo[0], hi[0], hi[0] - lo[0], p["ff"]))
            print("  bbox  Z %.1f..%.1f (%.1f, D+max(E,OD/2) %.1f)"
                  % (lo[2], hi[2], hi[2] - lo[2], p["D"] + max(p["E"], fl["od"] / 2.0)))
            print("  bbox  Y %.1f..%.1f (%.1f, OD %.1f)"
                  % (lo[1], hi[1], hi[1] - lo[1], max(p["H"], fl["od"])))
            if std == 'ansi':
                print("  wall %.1f  mass %.2f kg (katalog %.1f, %+.1f%%)"
                      % (d["params"]["t"], d["mass"], p["wt"],
                         (d["mass"] - p["wt"]) / p["wt"] * 100))
            else:
                print("  wall %.1f  mass %.2f kg (estimasi; katalog ANSI %.1f)"
                      % (d["params"]["t"], d["mass"], p["wt"]))
            tag = "check_dn%d" % dn if std == 'ansi' else "check_dn%d_pn10" % dn
            write_obj(d, os.path.join(OUT, tag + ".obj"), tag)
            info = dict(dn=dn, std=std, mass=d["mass"], volume=d["volume"],
                        bbox=d["bbox"], flange=fl, params=d["params"],
                        groups=[dict(name=g["name"], vol=g["vol"],
                                     mass=g["mass"]) for g in d["groups"]])
            with open(os.path.join(OUT, "expected_%s.json" % tag), "w") as fh:
                json.dump(info, fh, indent=1)
