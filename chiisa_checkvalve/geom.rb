# encoding: UTF-8
# Primitif mesh murni (tanpa API SketchUp), supaya bisa diuji headless.
# Semua koordinat dalam milimeter.

module Chiisa
  module CheckValve
    module Geom
      module_function

      TAU = 2.0 * Math::PI

      def signed_area(pts)
        a = 0.0
        n = pts.length
        n.times do |i|
          j = (i + 1) % n
          a += pts[i][0] * pts[j][1] - pts[j][0] * pts[i][1]
        end
        a / 2.0
      end

      def tet(a, b, c)
        (a[0] * (b[1] * c[2] - b[2] * c[1]) -
         a[1] * (b[0] * c[2] - b[2] * c[0]) +
         a[2] * (b[0] * c[1] - b[1] * c[0])) / 6.0
      end

      def volume(verts, polys)
        v = 0.0
        polys.each do |fc|
          (1...(fc.length - 1)).each do |k|
            v += tet(verts[fc[0]], verts[fc[k]], verts[fc[k + 1]])
          end
        end
        v
      end

      def outward(verts, polys)
        volume(verts, polys) < 0.0 ? polys.map { |fc| fc.reverse } : polys
      end

      def point(t, r, th, axis)
        c = Math.cos(th)
        s = Math.sin(th)
        case axis
        when :z then [r * c, r * s, t]
        when :y then [r * c, t, r * s]
        else [t, r * c, r * s]
        end
      end

      # Profil [r, t] tertutup, diputar mengelilingi sumbu.
      def revolve(profile, seg, axis = :x)
        prof = profile.map { |q| [q[0].to_f, q[1].to_f] }
        prof = prof.reverse if signed_area(prof) < 0.0
        n = prof.length
        verts = []
        prof.each do |r, t|
          seg.times { |j| verts << point(t, r, TAU * j / seg, axis) }
        end
        polys = []
        n.times do |i|
          i2 = (i + 1) % n
          seg.times do |j|
            j2 = (j + 1) % seg
            polys << [i * seg + j, i2 * seg + j, i2 * seg + j2, i * seg + j2]
          end
        end
        [verts, outward(verts, polys)]
      end

      def cylinder(r, a0, a1, seg, axis = :z, center = [0.0, 0.0, 0.0])
        return [[], []] if r <= 0.0
        verts = [point(a0, 0.0, 0.0, axis)]
        seg.times { |j| verts << point(a0, r, TAU * j / seg, axis) }
        verts << point(a1, 0.0, 0.0, axis)
        seg.times { |j| verts << point(a1, r, TAU * j / seg, axis) }
        cb = 0
        ct = 1 + seg
        rb = lambda { |j| 1 + (j % seg) }
        rt = lambda { |j| 1 + seg + 1 + (j % seg) }
        polys = []
        seg.times do |j|
          j2 = (j + 1) % seg
          polys << [cb, rb.call(j2), rb.call(j)]
          polys << [ct, rt.call(j), rt.call(j2)]
          polys << [rb.call(j), rb.call(j2), rt.call(j2), rt.call(j)]
        end
        verts = verts.map { |q| [q[0] + center[0], q[1] + center[1], q[2] + center[2]] }
        [verts, outward(verts, polys)]
      end

      def frustum(r0, r1, a0, a1, seg, axis = :z, center = [0.0, 0.0, 0.0])
        verts = [point(a0, 0.0, 0.0, axis)]
        seg.times { |j| verts << point(a0, r0, TAU * j / seg, axis) }
        verts << point(a1, 0.0, 0.0, axis)
        seg.times { |j| verts << point(a1, r1, TAU * j / seg, axis) }
        cb = 0
        ct = 1 + seg
        rb = lambda { |j| 1 + (j % seg) }
        rt = lambda { |j| 1 + seg + 1 + (j % seg) }
        polys = []
        seg.times do |j|
          j2 = (j + 1) % seg
          polys << [cb, rb.call(j2), rb.call(j)]
          polys << [ct, rt.call(j), rt.call(j2)]
          polys << [rb.call(j), rb.call(j2), rt.call(j2), rt.call(j)]
        end
        verts = verts.map { |q| [q[0] + center[0], q[1] + center[1], q[2] + center[2]] }
        [verts, outward(verts, polys)]
      end

      def box(cx, cy, cz, sx, sy, sz)
        hx = sx / 2.0
        hy = sy / 2.0
        hz = sz / 2.0
        v = [[cx - hx, cy - hy, cz - hz], [cx + hx, cy - hy, cz - hz],
             [cx + hx, cy + hy, cz - hz], [cx - hx, cy + hy, cz - hz],
             [cx - hx, cy - hy, cz + hz], [cx + hx, cy - hy, cz + hz],
             [cx + hx, cy + hy, cz + hz], [cx - hx, cy + hy, cz + hz]]
        f = [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4],
             [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
        [v, outward(v, f)]
      end

      def rot_z(verts, deg)
        a = deg * Math::PI / 180.0
        c = Math.cos(a)
        s = Math.sin(a)
        verts.map { |x, y, z| [x * c - y * s, x * s + y * c, z] }
      end

      def rot_y(verts, deg)
        a = deg * Math::PI / 180.0
        c = Math.cos(a)
        s = Math.sin(a)
        verts.map { |x, y, z| [x * c + z * s, y, -x * s + z * c] }
      end

      def move(verts, dx = 0.0, dy = 0.0, dz = 0.0)
        verts.map { |x, y, z| [x + dx, y + dy, z + dz] }
      end

      def merge(parts)
        verts = []
        polys = []
        parts.each do |v, f|
          base = verts.length
          verts.concat(v)
          f.each { |fc| polys << fc.map { |i| i + base } }
        end
        [verts, polys]
      end

      # Prisma dari poligon konveks di bidang YZ, diekstrusi sepanjang X.
      # pts = [[y, z], ...] berurutan mengelilingi poligon.
      def extrude_yz(pts, x0, x1)
        n = pts.length
        verts = pts.map { |y, z| [x0, y, z] } + pts.map { |y, z| [x1, y, z] }
        polys = []
        n.times do |i|
          j = (i + 1) % n
          polys << [i, j, n + j, n + i]
        end
        (1...(n - 1)).each do |k|
          polys << [0, k, k + 1]
          polys << [n, n + k + 1, n + k]
        end
        [verts, outward(verts, polys)]
      end

      # Pegas helix kawat persegi, sumbu Z, dari z0 ke z1.
      def helix(r_coil, r_wire, z0, z1, turns, seg = 16)
        n = (turns * seg).round
        verts = []
        (0..n).each do |i|
          t = i.to_f / n
          a = TAU * turns * t
          c = Math.cos(a)
          s = Math.sin(a)
          z = z0 + (z1 - z0) * t
          [[r_wire, r_wire], [-r_wire, r_wire],
           [-r_wire, -r_wire], [r_wire, -r_wire]].each do |du, dz|
            rr = r_coil + du
            verts << [rr * c, rr * s, z + dz]
          end
        end
        polys = []
        n.times do |i|
          4.times do |k|
            k2 = (k + 1) % 4
            polys << [i * 4 + k, i * 4 + k2, (i + 1) * 4 + k2, (i + 1) * 4 + k]
          end
        end
        b = n * 4
        polys << [0, 1, 2, 3]
        polys << [b + 3, b + 2, b + 1, b]
        [verts, outward(verts, polys)]
      end

      # Pelat flange berlubang. Topologi segitiga diambil dari PLATE_TRIS.
      def plate_solid(x0, x1, ro, ri, rb, rh, n_holes, tris,
                      seg_out = 56, seg_in = 56, seg_hole = 12)
        pts = []
        seg_out.times do |i|
          a = TAU * i / seg_out
          pts << [ro * Math.cos(a), ro * Math.sin(a)]
        end
        seg_in.times do |i|
          a = -TAU * i / seg_in
          pts << [ri * Math.cos(a), ri * Math.sin(a)]
        end
        n_holes.times do |k|
          a = TAU * k / n_holes + Math::PI / n_holes
          cx = rb * Math.cos(a)
          cy = rb * Math.sin(a)
          seg_hole.times do |m|
            b = a - TAU * m / seg_hole
            pts << [cx + rh * Math.cos(b), cy + rh * Math.sin(b)]
          end
        end

        n = pts.length
        verts = pts.map { |y, z| [x0, y, z] } + pts.map { |y, z| [x1, y, z] }
        polys = []
        tris.each do |a, b, c|
          polys << [a, c, b]
          polys << [n + a, n + b, n + c]
        end
        seg_out.times do |i|
          j = (i + 1) % seg_out
          polys << [i, j, n + j, n + i]
        end
        seg_in.times do |i|
          a = seg_out + i
          b = seg_out + (i + 1) % seg_in
          polys << [a, b, n + b, n + a]
        end
        base = seg_out + seg_in
        n_holes.times do |k|
          seg_hole.times do |m|
            a = base + k * seg_hole + m
            b = base + k * seg_hole + (m + 1) % seg_hole
            polys << [a, b, n + b, n + a]
          end
        end
        [verts, polys]
      end
    end
  end
end
