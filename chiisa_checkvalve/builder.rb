# encoding: UTF-8
# Builder swing check valve Mueller (ANSI B16.1 Class 125).
# Menghasilkan mesh murni dalam mm; tidak memakai API SketchUp.

module Chiisa
  module CheckValve
    module Builder
      module_function

      # Mengembalikan Hash:
      #   :verts  [[x,y,z], ...] mm
      #   :polys  [[i,j,k,(l)], ...] index 0-based
      #   :groups [{:name, :start, :count, :color, :density, :volume, :mass}, ...]
      def build(dn, std = :ansi)
        p = SIZES[dn.to_i]
        raise ArgumentError, "ukuran DN#{dn} tidak ada di katalog" if p.nil?
        std = std.to_s.downcase == 'pn10' ? :pn10 : :ansi
        fl = if std == :pn10
               PN10[dn.to_i]
             else
               { :od => p[:h], :bcd => p[:j], :n => p[:n], :hole => p[:hl],
                 :thick => p[:g], :src => 'cat' }
             end
        f_od = fl[:od].to_f
        f_bcd = fl[:bcd].to_f
        f_n = fl[:n].to_i
        f_hole = fl[:hole].to_f
        f_t = fl[:thick].to_f

        big_d = p[:d].to_f          # D: centerline ke puncak eye
        e = p[:e].to_f              # E: centerline ke bawah
        ff = p[:ff].to_f
        g = p[:g].to_f
        h = p[:h].to_f
        j = p[:j].to_f
        k = p[:k].to_f
        nh = p[:n].to_i
        hl = p[:hl].to_f
        wt = p[:wt].to_f

        r_body = h / 2.0
        ez = e / r_body                  # skala Z bodi supaya dasar globe = -E
        rk = k / 2.0
        t = p[:wall].to_f
        r_in = r_body - t

        plate_t = f_t + 1.0
        bx0 = -ff / 2.0 + plate_t - 1.0
        bx1 = ff / 2.0 - plate_t + 1.0
        xc = -0.02 * ff
        xc_in = xc - 0.055 * ff
        x_seat = -0.20 * ff

        r_hub = [0.80 * r_body, rk + 1.6 * t].min
        alpha = Math.asin([0.999, r_hub / r_body].min)
        cos_a = Math.cos(alpha)

        verts = []
        polys = []
        groups = []
        add = lambda do |name, vf|
          v, f = vf
          raise "mesh kosong: #{name}" if v.empty?
          start = verts.length
          verts.concat(v)
          f.each { |fc| polys << fc.map { |i| i + start } }
          groups << { :name => name, :start => start, :count => v.length,
                      :color => COLORS[name], :density => DENSITY[name] }
        end

        # 1. body (shell putar + skalaz Z)
        prof = []
        prof << [r_hub, bx0]
        x_globe_in = xc - r_body * cos_a
        prof << [r_hub, x_globe_in]
        arc_n = 24
        (1...arc_n).each do |i|
          ph = (Math::PI - alpha) - (Math::PI - 2.0 * alpha) * i / arc_n
          prof << [r_body * Math.sin(ph), xc + r_body * Math.cos(ph)]
        end
        x_globe_out = xc + r_body * cos_a
        prof << [r_hub, x_globe_out]
        prof << [r_hub, bx1]
        prof << [rk + 0.2, bx1]
        rbore = rk + 0.2
        x_out_bore = xc_in + Math.sqrt([0.0, r_in**2 - rbore**2].max)
        prof << [rbore, x_out_bore]
        phi_out = Math.asin([1.0, rbore / r_in].min)
        phi_seat = Math.acos([[1.0, (x_seat - xc_in) / r_in].min, -1.0].max)
        if phi_seat <= phi_out
          raise "dudukan di luar rongga DN#{dn}"
        end
        (1...arc_n).each do |i|
          ph = phi_out + (phi_seat - phi_out) * i / arc_n
          prof << [r_in * Math.sin(ph), xc_in + r_in * Math.cos(ph)]
        end
        cav_seat = r_in * Math.sin(phi_seat)
        prof << [cav_seat, x_seat]
        prof << [rbore, x_seat]
        prof << [rbore, bx0]
        v, f = Geom.revolve(prof, dn >= 250 ? 32 : 28, :x)
        v = v.map { |x, y, z| [x, y, z * ez] }
        add.call('body', [v, f])

        # 2. flange + lubang baut
        tris = PLATE_TRIS[f_n]
        [[-ff / 2.0, -ff / 2.0 + plate_t], [ff / 2.0 - plate_t, ff / 2.0]].each_with_index do |(x0, x1), i|
          vf = Geom.plate_solid(x0, x1, f_od / 2.0, rk, f_bcd / 2.0, f_hole / 2.0, f_n, tris)
          add.call(i.zero? ? 'flange_in' : 'flange_out', vf)
        end

        # 3. leher + cover
        sd = dn <= 100 ? 8.0 : (dn <= 250 ? 10.0 : 12.0)
        n_stud = dn <= 200 ? 4 : 8
        nut_h = 1.6 * sd
        z_joint = r_body + 0.42 * (big_d - r_body)
        eye_ro = 0.05 * k + 10.0
        z_ctop = big_d - 2.0 * eye_ro
        c_t = z_ctop - z_joint
        r_cover = 0.62 * r_body
        r_neck = 0.55 * r_body
        r_neck_in = r_neck - [6.0, 0.06 * k].max
        fl_t = 0.05 * k
        z_nbot = 0.78 * r_body
        r_stud = r_neck + 0.9 * sd
        r_fl = [r_cover, r_stud + 1.6 * sd].max + 0.01 * k
        z_ear = z_joint + 0.55 * c_t

        prof = [[r_neck_in, z_nbot], [r_neck, z_nbot],
                [r_neck, z_joint - fl_t], [r_fl, z_joint - fl_t],
                [r_fl, z_joint], [r_neck_in, z_joint]]
        v, f = Geom.revolve(prof, 32, :z)
        add.call('neck', [Geom.move(v, xc, 0.0, 0.0), f])

        prof = [[0.0, z_joint], [r_cover, z_joint],
                [r_cover, z_joint + 0.50 * c_t],
                [0.60 * r_cover, z_joint + 0.55 * c_t],
                [0.0, z_ctop]]
        v, f = Geom.revolve(prof, 32, :z)
        cover_parts = [[Geom.move(v, xc, 0.0, 0.0), f]]

        # lifting eye: torus sumbu Y + dudukan
        major = 0.65 * eye_ro
        minor = 0.35 * eye_ro
        prof = (0...12).map do |i|
          [major + minor * Math.cos(Geom::TAU * i / 12),
           minor * Math.sin(Geom::TAU * i / 12)]
        end
        v, f = Geom.revolve(prof, 16, :y)
        v = Geom.move(v, xc, 0.0, z_ctop + eye_ro)
        eye_parts = [[v, f]]
        eye_parts << Geom.cylinder(0.55 * eye_ro, z_ctop - 1.0,
                                   z_ctop + 0.7 * eye_ro, 16, :z, [xc, 0.0, 0.0])
        add.call('eye', Geom.merge(eye_parts))

        # kuping cover + stud + mur
        stud_parts = []
        n_stud.times do |i|
          a = Geom::TAU * i / n_stud + Math::PI / n_stud
          px = xc + r_stud * Math.cos(a)
          py = r_stud * Math.sin(a)
          cover_parts << Geom.cylinder(1.55 * sd, z_joint, z_ear, 12, :z,
                                       [px, py, 0.0])
          z1 = z_ear + nut_h + 2.0
          stud_parts << Geom.cylinder(sd * 0.55, z_joint - fl_t - 0.5, z1,
                                      10, :z, [px, py, 0.0])
          stud_parts << Geom.cylinder(sd * 1.05, z_ear, z_ear + nut_h, 6, :z,
                                      [px, py, 0.0])
          stud_parts << Geom.cylinder(sd * 1.05, z_joint - fl_t - nut_h - 0.5,
                                      z_joint - fl_t - 0.5, 6, :z, [px, py, 0.0])
        end
        add.call('cover', Geom.merge(cover_parts))
        add.call('studs', Geom.merge(stud_parts))

        # 4. seat ring + disc
        ring_t = 0.10 * rk + 2.0
        cav1 = Math.sqrt([0.0, r_in**2 - (x_seat + ring_t - xc_in)**2].max)
        r_ring = [rk + 0.13 * k, 0.95 * [cav1, rk + 1.0].max].min
        prof = [[rk, x_seat], [r_ring, x_seat],
                [r_ring, x_seat + 0.65 * ring_t], [rk, x_seat + ring_t]]
        add.call('seat_ring', Geom.revolve(prof, 32, :x))

        r_d = 1.02 * rk
        t_d = 0.18 * rk
        tilt = 15.0
        x_d = x_seat + ring_t + t_d / 2.0 * Math.cos(tilt * Math::PI / 180.0) + 0.6

        disc_parts = []
        disc_parts << Geom.cylinder(r_d, -t_d / 2.0, t_d / 2.0, 32, :x)
        prof = [[0.72 * r_d, -t_d / 2.0 - 3.0], [0.97 * r_d, -t_d / 2.0 - 3.0],
                [0.97 * r_d, -t_d / 2.0], [0.72 * r_d, -t_d / 2.0]]
        disc_parts << Geom.revolve(prof, 32, :x)
        arm_len = 0.14 * k
        disc_parts << Geom.box(0.0, 0.0, (r_d + arm_len) / 2.0,
                               t_d * 1.25, 0.18 * k, r_d + arm_len)
        v, f = Geom.merge(disc_parts)
        v = Geom.rot_y(v, -tilt)
        v = Geom.move(v, x_d, 0.0, 0.0)
        add.call('disc', [v, f])

        # 5. hinge pin
        arm_top = r_d + arm_len
        rad = tilt * Math::PI / 180.0
        x_p = x_d - arm_top * Math.sin(rad)
        z_p = arm_top * Math.cos(rad)
        y_cav = [Math.sqrt([0.0, r_in**2 - (x_p - xc_in)**2 - z_p**2].max), 0.25 * k].max
        add.call('pin', Geom.cylinder(0.045 * k + 2.0, -y_cav, y_cav, 16, :y,
                                      [x_p, 0.0, z_p]))

        # 6. boss samping
        bx = -0.06 * ff
        bz = 0.12 * r_body
        boss_parts = []
        [-1.0, 1.0].each do |sgn|
          ys = Math.sqrt([0.0, r_body**2 - (bx - xc)**2 - bz**2].max)
          boss_parts << Geom.cylinder(0.10 * k + 4.0, sgn * 0.72 * ys,
                                      sgn * [ys + 0.045 * k, r_body - 0.5].min,
                                      16, :y, [bx, 0.0, bz])
        end
        add.call('boss', Geom.merge(boss_parts))

        # 7. boss drain + plug
        dx = -0.30 * ff
        dz = -Math.sqrt([0.0, r_body**2 - (dx - xc)**2].max)
        add.call('boss_drain', Geom.cylinder(0.08 * k + 4.0, dz + 0.02 * k,
                                             dz - 0.05 * k, 16, :z, [dx, 0.0, 0.0]))
        add.call('plug', Geom.cylinder(0.055 * k + 2.0, dz - 0.05 * k,
                                       dz - 0.11 * k, 6, :z, [dx, 0.0, 0.0]))

        # 8. volume + massa
        total_vol = 0.0
        total_mass = 0.0
        groups.each do |grp|
          base = grp[:start]
          sv = verts[base, grp[:count]]
          sf = []
          polys.each do |fc|
            next unless fc[0] >= base && fc[0] < base + grp[:count]
            sf << fc.map { |i| i - base }
          end
          vol = Geom.volume(sv, sf).abs
          grp[:volume] = vol
          grp[:mass] = vol / 1000.0 * grp[:density] / 1000.0
          total_vol += vol
          total_mass += grp[:mass]
        end

        {
          :dn => dn.to_i,
          :verts => verts,
          :polys => polys,
          :groups => groups,
          :volume => total_vol,
          :mass => total_mass,
          :meta => p,
          :std => std,
          :flange => fl,
          :params => { :r_body => r_body, :t => t, :ez => ez, :x_seat => x_seat,
                       :x_d => x_d, :x_p => x_p, :z_p => z_p,
                       :r_d => r_d, :r_ring => r_ring, :cav_seat => cav_seat,
                       :z_joint => z_joint, :z_ctop => z_ctop }
        }
      end

      # Wafer dual plate check valve (KITZ PN16FWNBM / PN16FWNBME).
      # Bentuk kembali Hash yang sama dengan build(), ditambah :type => :wafer.
      def build_wafer(dn, seat = 'nbr')
        p = WAFER[dn.to_i]
        raise ArgumentError, "ukuran DN#{dn} tidak ada di katalog wafer" if p.nil?
        seat = seat.to_s.downcase
        seat = 'nbr' unless WAFER_SEATS.key?(seat)
        sd = WAFER_SEATS[seat]

        big_d = p[:d_od].to_f
        l = p[:l].to_f
        r1 = p[:d1].to_f / 2.0
        r0 = p[:d].to_f / 2.0
        db = p[:d].to_f
        r = big_d / 2.0
        x0 = -l / 2.0
        x1 = l / 2.0
        seg = dn.to_i <= 100 ? 40 : (dn.to_i <= 200 ? 48 : 56)

        # --- parameter disc (dua plat setengah lingkaran) -------------------
        t_pl = [4.0, 0.05 * db].max
        r_pl = r0 - 1.0                 # clearance 1 mm ke liner
        r_pin = [4.0, 0.045 * db].max
        y_c = r_pin + 0.4               # sisi lurus plat, lewat di luar pin
        tilt = 15.0                     # bukaan plat (derajat)

        verts = []
        polys = []
        groups = []
        add = lambda do |name, vf, color = nil, dens = nil|
          v, f = vf
          raise "mesh kosong: #{name}" if v.empty?
          start = verts.length
          verts.concat(v)
          f.each { |fc| polys << fc.map { |i| i + start } }
          groups << { :name => name, :start => start, :count => v.length,
                      :color => color || WAFER_COLORS[name],
                      :density => dens || WAFER_DENSITY[name] }
        end

        # --- bodi: ring + boss atas/bawah -----------------------------------
        p_prot = 0.05 * big_d
        br = [11.0, 0.10 * big_d].max
        z_b0 = r1 + 0.35 * (r - r1)
        body_parts = []
        body_parts << Geom.revolve([[r1, x0], [r, x0], [r, x1], [r1, x1]], seg, :x)
        body_parts << Geom.cylinder(br, z_b0, r + p_prot, 32, :z)
        body_parts << Geom.cylinder(br, -z_b0, -(r + p_prot), 32, :z)
        add.call('body', Geom.merge(body_parts))

        # --- seat karet divulkanisir (liner di bore) ------------------------
        # OD sedikit menembus bodi (0,5 mm) supaya tidak ada permukaan
        # koinsiden dengan bore; muka seat menonjol 0,2 mm seperti aslinya.
        r_seat = r1 + 0.5
        x0s = x0 + 0.2
        x1s = x1 - 0.2
        add.call('seat',
                 Geom.revolve([[r0, x0s], [r_seat, x0s], [r_seat, x1s], [r0, x1s]],
                              seg, :x),
                 sd[:color], sd[:density])

        # --- dua plat (segment lingkaran) -----------------------------------
        z_c = Math.sqrt([0.0, r_pl**2 - y_c**2].max)
        a_top = Math.atan2(z_c, y_c)
        arc_n = 24
        seg_pts = []
        (0..arc_n).each do |k|
          a = a_top - 2.0 * a_top * k / arc_n
          seg_pts << [r_pl * Math.cos(a), r_pl * Math.sin(a)]
        end
        plate_up = Geom.extrude_yz(seg_pts, -t_pl / 2.0, t_pl / 2.0)
        plate_dn = Geom.extrude_yz(seg_pts.map { |y, z| [-y, z] },
                                   -t_pl / 2.0, t_pl / 2.0)
        plate_up[0] = Geom.rot_z(plate_up[0], -tilt)
        plate_dn[0] = Geom.rot_z(plate_dn[0], tilt)
        add.call('disc', Geom.merge([plate_up, plate_dn]))

        # --- pin vertikal ---------------------------------------------------
        add.call('pin', Geom.cylinder(r_pin, -(r - 2.0), r - 2.0, 20, :z))

        # --- pegas (dua koil di ujung plat) ---------------------------------
        z_spr = 0.80 * r_pl
        spr_h = [12.0, 0.09 * db].max
        coil_r = r_pin + 1.2
        wire = [1.5, 0.10 * r_pin].max
        spr_parts = []
        [1.0, -1.0].each do |sgn|
          spr_parts << Geom.helix(coil_r, wire, sgn * z_spr - spr_h / 2.0,
                                  sgn * z_spr + spr_h / 2.0, 3, 16)
        end
        add.call('spring', Geom.merge(spr_parts))

        # --- plug atas + drain bawah ----------------------------------------
        pr = 0.45 * br
        hh = 0.9 * pr
        z_top = r + p_prot
        add.call('plug', Geom.merge([
          Geom.cylinder(0.62 * pr, z_top - 6.0, z_top + 1.0, 12, :z),
          Geom.revolve([[0.0, z_top], [pr, z_top], [pr, z_top + hh],
                        [0.0, z_top + hh]], 6, :z)
        ]))
        add.call('plug_drain', Geom.merge([
          Geom.cylinder(0.62 * pr, -z_top - 1.0, -z_top + 6.0, 12, :z),
          Geom.revolve([[0.0, -z_top - hh], [pr, -z_top - hh],
                        [pr, -z_top], [0.0, -z_top]], 6, :z)
        ]))

        # --- volume + massa --------------------------------------------------
        total_vol = 0.0
        total_mass = 0.0
        groups.each do |grp|
          base = grp[:start]
          sv = verts[base, grp[:count]]
          sf = []
          polys.each do |fc|
            next unless fc[0] >= base && fc[0] < base + grp[:count]
            sf << fc.map { |i| i - base }
          end
          vol = Geom.volume(sv, sf).abs
          grp[:volume] = vol
          grp[:mass] = vol / 1000.0 * grp[:density] / 1000.0
          total_vol += vol
          total_mass += grp[:mass]
        end

        {
          :type => :wafer,
          :dn => dn.to_i,
          :seat => seat,
          :verts => verts,
          :polys => polys,
          :groups => groups,
          :volume => total_vol,
          :mass => total_mass,
          :meta => p,
          :flange => { :od => big_d, :src => 'kitz' },
          :params => { :r => r, :r1 => r1, :r0 => r0, :l => l,
                       :t_plate => t_pl, :r_plate => r_pl, :r_pin => r_pin,
                       :tilt => tilt, :z_top => z_top + hh,
                       :boss_r => br, :boss_prot => p_prot }
        }
      end

      def bbox(data)
        lo = [1.0e12, 1.0e12, 1.0e12]
        hi = [-1.0e12, -1.0e12, -1.0e12]
        data[:verts].each do |v|
          3.times do |i|
            lo[i] = v[i] if v[i] < lo[i]
            hi[i] = v[i] if v[i] > hi[i]
          end
        end
        [lo, hi]
      end
    end
  end
end
