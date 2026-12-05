# encoding: UTF-8
"""Cari tebal dinding per DN supaya massa model = berat katalog."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_checkvalve as g


def mass(dn, t):
    return g.build(dn, wall=t)["mass"]


print("dn  wall   mass     target   err%")
walls = {}
for dn in sorted(g.SIZES):
    wt = g.SIZES[dn]["wt"]
    lo, hi = 3.0, 90.0
    for _ in range(60):
        mid = (lo + hi) / 2.0
        if mass(dn, mid) < wt:
            lo = mid
        else:
            hi = mid
    t = (lo + hi) / 2.0
    mm = mass(dn, t)
    walls[dn] = t
    print("%3d %6.2f %9.2f %8.1f %+6.2f" % (dn, t, mm, wt, (mm - wt) / wt * 100))

print()
print("WALL =", {k: round(v, 2) for k, v in walls.items()})
