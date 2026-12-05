# encoding: UTF-8
"""Generator wafer dual plate check valve (KITZ PN16FWNBM / PN16FWNBME).

Acuan: data sheet KITZ "PN16 IRON WAFER CHECK VALVE", tabel Dimensions.
Geometri dalam (plat, pin, pegas, boss) adalah aproksimasi layout; yang
mengikuti katalog hanya L, D, d1, d.

Skrip ini pembanding untuk builder Ruby (paritas < 1 ppm), bukan program
produksi.
"""
import math
import os
import sys
import json

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_checkvalve as G

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
os.makedirs(OUT, exist_ok=True)

# DN: nps, L (face-to-face), D (OD bodi), d1 (bore logam), d (bore bersih)
WAFER = {
    50:  dict(nps="2",     l=54,  d_od=109, d1=60,  d=55),
    65:  dict(nps="2.1/2", l=54,  d_od=129, d1=73,  d=68),
    80:  dict(nps="3",     l=57,  d_od=144, d1=89,  d=82),
    100: dict(nps="4",     l=64,  d_od=164, d1=114, d=112),
    125: dict(nps="5",     l=70,  d_od=194, d1=141, d=134),
    150: dict(nps="6",     l=76,  d_od=220, d1=168, d=163),
    200: dict(nps="8",     l=95,  d_od=275, d1=219, d=207),
    250: dict(nps="10",    l=108, d_od=331, d1=273, d=263),
    300: dict(nps="12",    l=143, d_od=386, d1=324, d=305),
}

SEATS = dict(
    nbr=dict(label="NBR", color=(0x2B, 0x2B, 0x2B), dens=1.30),
    epdm=dict(label="EPDM", color=(0x34, 0x3A, 0x34), dens=1.00),
)

IRON = (0x2F, 0x6F, 0x9F)
DISC = (0xB9, 0xC0, 0xC8)
STEEL = (0xC9, 0xCE, 0xD4)
SPRING = (0xD4, 0xD9, 0xDE)


def extrude_yz(pts, x0, x1):
    n = len(pts)
    verts = [(x0, y, z) for (y, z) in pts] + [(x1, y, z) for (y, z) in pts]
    faces = []
    for i in range(n):
        j = (i + 1) % n
        faces.append([i, j, n + j, n + i])
    for k in range(1, n - 1):
        faces.append([0, k, k + 1])
        faces.append([n, n + k + 1, n + k])
    return verts, G._outward(verts, faces)


def helix(r_coil, r_wire, z0, z1, turns, seg=16):
    n = int(round(turns * seg))
    verts = []
    for i in range(n + 1):
        t = i / float(n)
        a = G.TAU * turns * t
        c, s = math.cos(a), math.sin(a)
        z = z0 + (z1 - z0) * t
        for du, dz in ((r_wire, r_wire), (-r_wire, r_wire),
                       (-r_wire, -r_wire), (r_wire, -r_wire)):
            rr = r_coil + du
            verts.append((rr * c, rr * s, z + dz))
    faces = []
    for i in range(n):
        for k in range(4):
            k2 = (k + 1) % 4
            faces.append([i * 4 + k, i * 4 + k2,
                          (i + 1) * 4 + k2, (i + 1) * 4 + k])
    b = n * 4
    faces.append([0, 1, 2, 3])
    faces.append([b + 3, b + 2, b + 1, b])
    return verts, G._outward(verts, faces)


def build_wafer(dn, seat="nbr"):
    p = WAFER[int(dn)]
    seat = seat if seat in SEATS else "nbr"
    sd = SEATS[seat]

    big_d = float(p["d_od"])
    l = float(p["l"])
    r1 = float(p["d1"]) / 2.0
    r0 = float(p["d"]) / 2.0
    db = float(p["d"])
    r = big_d / 2.0
    x0 = -l / 2.0
    x1 = l / 2.0
    seg = 40 if int(dn) <= 100 else (48 if int(dn) <= 200 else 56)

    t_pl = max(4.0, 0.05 * db)
    r_pl = r0 - 1.0
    r_pin = max(4.0, 0.045 * db)
    y_c = r_pin + 0.4
    tilt = 15.0

    m = G.Mesh()

    p_prot = 0.05 * big_d
    br = max(11.0, 0.10 * big_d)
    z_b0 = r1 + 0.35 * (r - r1)
    body = []
    body.append(G.revolve([(r1, x0), (r, x0), (r, x1), (r1, x1)], seg, "X"))
    body.append(G.cylinder(br, z_b0, r + p_prot, 32, "Z"))
    body.append(G.cylinder(br, -z_b0, -(r + p_prot), 32, "Z"))
    m.add(*G.merge(body), "body", IRON, 7.20)

    r_seat = r1 + 0.5
    x0s = x0 + 0.2
    x1s = x1 - 0.2
    m.add(*G.revolve([(r0, x0s), (r_seat, x0s), (r_seat, x1s), (r0, x1s)], seg, "X"),
          "seat", sd["color"], sd["dens"])

    z_c = math.sqrt(max(0.0, r_pl ** 2 - y_c ** 2))
    a_top = math.atan2(z_c, y_c)
    arc_n = 24
    seg_pts = []
    for k in range(arc_n + 1):
        a = a_top - 2.0 * a_top * k / arc_n
        seg_pts.append((r_pl * math.cos(a), r_pl * math.sin(a)))
    pu = extrude_yz(seg_pts, -t_pl / 2.0, t_pl / 2.0)
    pd = extrude_yz([(-y, z) for (y, z) in seg_pts], -t_pl / 2.0, t_pl / 2.0)
    pu = (G.rot_z(pu[0], -tilt), pu[1])
    pd = (G.rot_z(pd[0], tilt), pd[1])
    m.add(*G.merge([pu, pd]), "disc", DISC, 8.00)

    m.add(*G.cylinder(r_pin, -(r - 2.0), r - 2.0, 20, "Z"), "pin", STEEL, 7.90)

    z_spr = 0.80 * r_pl
    spr_h = max(12.0, 0.09 * db)
    coil_r = r_pin + 1.2
    wire = max(1.5, 0.10 * r_pin)
    spr = []
    for sgn in (1.0, -1.0):
        spr.append(helix(coil_r, wire, sgn * z_spr - spr_h / 2.0,
                         sgn * z_spr + spr_h / 2.0, 3, 16))
    m.add(*G.merge(spr), "spring", SPRING, 7.90)

    pr = 0.45 * br
    hh = 0.9 * pr
    z_top = r + p_prot
    m.add(*G.merge([
        G.cylinder(0.62 * pr, z_top - 6.0, z_top + 1.0, 12, "Z"),
        G.revolve([(0.0, z_top), (pr, z_top), (pr, z_top + hh),
                   (0.0, z_top + hh)], 6, "Z")]), "plug", STEEL, 7.90)
    m.add(*G.merge([
        G.cylinder(0.62 * pr, -z_top - 1.0, -z_top + 6.0, 12, "Z"),
        G.revolve([(0.0, -z_top - hh), (pr, -z_top - hh),
                   (pr, -z_top), (0.0, -z_top)], 6, "Z")]),
          "plug_drain", STEEL, 7.90)

    vol = 0.0
    mass = 0.0
    for g in m.groups:
        sv = m.v[g["start"]:g["start"] + g["nv"]]
        sf = [[i - g["start"] for i in fc] for fc in m.f
              if g["start"] <= fc[0] < g["start"] + g["nv"]]
        gv = abs(G._vol(sv, sf))
        g["vol"] = gv
        g["mass"] = gv / 1000.0 * g["dens"] / 1000.0
        vol += gv
        mass += g["mass"]

    lo, hi = m.bbox()
    return dict(dn=int(dn), type="wafer", seat=seat, verts=m.v, faces=m.f,
                groups=m.groups, volume=vol, mass=mass, bbox=[lo, hi],
                meta=p,
                params=dict(r=r, r1=r1, r0=r0, l=l, t_plate=t_pl,
                            r_plate=r_pl, r_pin=r_pin, tilt=tilt,
                            z_top=z_top + hh, boss_r=br, boss_prot=p_prot))


if __name__ == "__main__":
    dns = [int(a) for a in sys.argv[1:]] or sorted(WAFER)
    for dn in dns:
        for seat in ("nbr", "epdm"):
            d = build_wafer(dn, seat)
            lo, hi = d["bbox"]
            print("WCV DN%d %s  L %.1f  D %.1f  massa %.2f kg"
                  % (dn, seat.upper(), hi[0] - lo[0], hi[1] - lo[1], d["mass"]))
            tag = "wafer_dn%d_%s" % (dn, seat)
            G.write_obj(d, os.path.join(OUT, tag + ".obj"), tag)
            info = dict(dn=dn, type="wafer", seat=seat, mass=d["mass"],
                        volume=d["volume"], bbox=d["bbox"],
                        params=d["params"],
                        groups=[dict(name=g["name"], vol=g["vol"],
                                     mass=g["mass"]) for g in d["groups"]])
            with open(os.path.join(OUT, "expected_%s.json" % tag), "w") as fh:
                json.dump(info, fh, indent=1)
