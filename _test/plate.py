# encoding: UTF-8
"""Flange plate dengan lubang baut, mesh murni (tanpa boolean).

Triangulasi muka memakai metode keyhole: lingkaran dalam dan tiap lubang
dihubungkan ke lingkaran luar lewat bridge radial, lalu ear clipping.
Vertex bridge dipakai ulang (bukan diduplikasi) supaya mesh tetap tertutup.
"""
import math

TAU = 2.0 * math.pi


def ring(n, r, a0=0.0):
    return [(r * math.cos(a0 + TAU * i / n), r * math.sin(a0 + TAU * i / n))
            for i in range(n)]


def _cross(a, b, c):
    return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])


def _inside(p, a, b, c):
    eps = 1e-7
    return (_cross(a, b, p) > eps and
            _cross(b, c, p) > eps and
            _cross(c, a, p) > eps)


def earclip(points, loop):
    """loop: daftar index titik (simple, CCW, boleh ada index berulang)."""
    idx = list(loop)
    tris = []
    guard = 0
    limit = 8 * len(idx) * len(idx)
    while len(idx) > 3 and guard < limit:
        guard += 1
        m = len(idx)
        found = False
        for k in range(m):
            i0 = idx[(k - 1) % m]
            i1 = idx[k]
            i2 = idx[(k + 1) % m]
            a, b, c = points[i0], points[i1], points[i2]
            if _cross(a, b, c) <= 1e-9:
                continue
            ok = True
            for j in idx:
                if j == i0 or j == i1 or j == i2:
                    continue
                if _inside(points[j], a, b, c):
                    ok = False
                    break
            if ok:
                tris.append((i0, i1, i2))
                idx.pop(k)
                found = True
                break
        if not found:
            return None
    if len(idx) == 3:
        tris.append((idx[0], idx[1], idx[2]))
    return tris


def plate_layout(ro, ri, rb, rh, n_holes, seg_out=56, seg_in=56, seg_hole=12):
    """Kembalikan (points, loop, tris, loops).

    points : titik 2D unik (y,z)
    loop   : urutan index poligon untuk ear clipping
    loops  : dict boundary -> daftar index (untuk dinding 3D)
    """
    points = []
    outer = []
    for i in range(seg_out):
        a = TAU * i / seg_out
        points.append((ro * math.cos(a), ro * math.sin(a)))
        outer.append(len(points) - 1)
    inner = []
    for i in range(seg_in):
        a = -TAU * i / seg_in          # arah CW
        points.append((ri * math.cos(a), ri * math.sin(a)))
        inner.append(len(points) - 1)

    hole_loops = []
    hole_angles = []
    for k in range(n_holes):
        a = TAU * k / n_holes + math.pi / n_holes
        cx, cy = rb * math.cos(a), rb * math.sin(a)
        hp = []
        for m in range(seg_hole):
            ang = a - TAU * m / seg_hole      # CW
            points.append((cx + rh * math.cos(ang), cy + rh * math.sin(ang)))
            hp.append(len(points) - 1)
        hole_loops.append(hp)
        hole_angles.append(a)

    # bridge tiap lubang ke vertex lingkaran luar terdekat sudutnya
    by_vertex = {}
    for hp, a in zip(hole_loops, hole_angles):
        oi = int(round((a % TAU) / TAU * seg_out)) % seg_out
        by_vertex.setdefault(oi, []).append(hp)

    loop = []
    for i in range(seg_out):
        loop.append(outer[i])
        if i == 0:
            loop.extend(inner)
            loop.append(inner[0])
            loop.append(outer[i])
        for hp in by_vertex.get(i, []):
            loop.extend(hp)
            loop.append(hp[0])
            loop.append(outer[i])

    tris = earclip(points, loop)
    if tris is None:
        raise RuntimeError('ear clipping gagal (n=%d, holes=%d)' % (len(loop), n_holes))
    loops = {'outer': outer, 'inner': inner, 'holes': hole_loops}
    return points, loop, tris, loops


def area(points, loop):
    a = 0.0
    n = len(loop)
    for i in range(n):
        j = (i + 1) % n
        a += points[loop[i]][0] * points[loop[j]][1] - points[loop[j]][0] * points[loop[i]][1]
    return a / 2.0


def plate_topology(n_holes, seg_out=56, seg_in=56, seg_hole=12):
    """Topologi tetap (index triangle) untuk jumlah lubang tertentu."""
    pts, loop, tris, loops = plate_layout(1.0, 0.6, 0.85, 0.06, n_holes,
                                          seg_out, seg_in, seg_hole)
    # index di layout sama untuk ukuran lain (urutan titik identik)
    return {
        'seg_out': seg_out, 'seg_in': seg_in, 'seg_hole': seg_hole,
        'n_points': len(pts), 'loop_len': len(loop),
        'tris': tris, 'loops': loops,
    }


def plate_solid(x0, x1, ro, ri, rb, rh, n_holes,
                seg_out=56, seg_in=56, seg_hole=12):
    points, loop, tris, loops = plate_layout(ro, ri, rb, rh, n_holes,
                                             seg_out, seg_in, seg_hole)
    n = len(points)
    verts = [(x0, y, z) for (y, z) in points] + [(x1, y, z) for (y, z) in points]
    faces = []
    for (a, b, c) in tris:
        faces.append((a, c, b))
        faces.append((n + a, n + b, n + c))

    def wall(a, b):
        faces.append((a, b, n + b, n + a))

    def loop_wall(lp):
        m = len(lp)
        for i in range(m):
            a, b = lp[i], lp[(i + 1) % m]
            wall(a, b)

    loop_wall(loops['outer'])
    loop_wall(loops['inner'])
    for hp in loops['holes']:
        loop_wall(hp)
    return verts, faces


if __name__ == '__main__':
    ro, ri, rb, rh, n = 171.0, 100.0, 149.0, 11.0, 8
    x0, x1 = -14.0, 15.0
    v, f = plate_solid(x0, x1, ro, ri, rb, rh, n)
    vol = 0.0
    for fc in f:
        for k in range(1, len(fc) - 1):
            a, b, c = fc[0], fc[k], fc[k + 1]
            va, vb, vc = v[a], v[b], v[c]
            vol += (va[0] * (vb[1] * vc[2] - vb[2] * vc[1]) -
                    va[1] * (vb[0] * vc[2] - vb[2] * vc[0]) +
                    va[2] * (vb[0] * vc[1] - vb[1] * vc[0])) / 6.0
    ana = (math.pi * (ro * ro - ri * ri) - n * math.pi * rh * rh) * (x1 - x0)
    p, lp, t, loops = plate_layout(ro, ri, rb, rh, n)
    print('n_points=%d loop=%d tris=%d' % (len(p), len(lp), len(t)))
    print('area poly  = %.3f mm2' % area(p, lp))
    print('area ana   = %.3f mm2' % (math.pi * (ro * ro - ri * ri) - n * math.pi * rh * rh))
    print('vol  mesh  = %.1f mm3' % abs(vol))
    print('vol  ana   = %.1f mm3' % ana)
    print('err  = %.4f %%' % (abs(abs(vol) - ana) / ana * 100.0))
    # cek tiap sisi dipakai dua kali
    cnt = {}
    for fc in f:
        for i in range(len(fc)):
            a, b = fc[i], fc[(i + 1) % len(fc)]
            k = (a, b) if a < b else (b, a)
            cnt[k] = cnt.get(k, 0) + 1
    bad = [k for k, c in cnt.items() if c != 2]
    print('closed=%s (%d sisi bermasalah)' % (len(bad) == 0, len(bad)))
