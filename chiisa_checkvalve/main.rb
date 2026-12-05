# encoding: UTF-8
# Menu, toolbar, dan pembuatan komponen (swing check + wafer check).

require 'sketchup.rb'
dir = File.dirname(__FILE__)
require File.join(dir, 'data')
require File.join(dir, 'plate_data')
require File.join(dir, 'geom')
require File.join(dir, 'builder')
require File.join(dir, 'dialog')

module Chiisa
  module CheckValve
    VERSION = '0.2.0' unless defined?(VERSION)

    module_function

    def std_label(std)
      std.to_s.downcase == 'pn10' ? 'PN10' : 'ANSI 125'
    end

    def std_norm(std)
      std.to_s.downcase == 'pn10' ? 'pn10' : 'ansi'
    end

    def seat_norm(seat)
      s = seat.to_s.downcase
      WAFER_SEATS.key?(s) ? s : 'nbr'
    end

    # Swing check valve Mueller. std = 'ansi' atau 'pn10'.
    def generate(dn, std = 'ansi')
      dn = dn.to_i
      std = std_norm(std)
      data = Builder.build(dn, std)
      name = "SCV DN#{dn} #{std_label(std)}"
      note = std == 'ansi' ? format('katalog %.1f', data[:meta][:wt]) : 'estimasi'
      place(name, "Chiisa Check Valve DN#{dn} #{std_label(std)}", data,
            format('DN%d %s dibuat: %d face, %.2f kg (%s)',
                   dn, std_label(std), data[:polys].length, data[:mass], note))
    end

    # Wafer dual plate check valve KITZ PN16. seat = 'nbr' atau 'epdm'.
    def generate_wafer(dn, seat = 'nbr')
      dn = dn.to_i
      seat = seat_norm(seat)
      data = Builder.build_wafer(dn, seat)
      label = WAFER_SEATS[seat][:label]
      name = "WCV DN#{dn} PN16 #{label}"
      place(name, "Chiisa Check Valve WCV DN#{dn} PN16 #{label}", data,
            format('WCV DN%d PN16 %s dibuat: %d face, %.2f kg (estimasi)',
                   dn, label, data[:polys].length, data[:mass]))
    end

    def place(name, op_name, data, message)
      model = Sketchup.active_model
      model.start_operation(op_name, true)
      begin
        cdef = definition_for(model, name, data)
        inst = model.active_entities.add_instance(cdef, ::Geom::Transformation.new)
        model.selection.clear
        model.selection.add(inst)
        model.commit_operation
      rescue StandardError => e
        model.abort_operation
        raise e
      end
      model.active_view.zoom_extents
      { :ok => true, :dn => data[:dn], :name => name,
        :mass => data[:mass], :message => message }
    end

    def definition_for(model, name, data)
      defs = model.definitions
      existing = defs[name]
      if existing
        return existing if existing.count_used_instances > 0
        defs.remove(existing)
      end
      cdef = defs.add(name)
      data[:groups].each do |g|
        grp = cdef.entities.add_group
        grp.name = g[:name].split('_').map { |s| s.capitalize }.join(' ')
        mesh = ::Geom::PolygonMesh.new(g[:count], data[:polys].length)
        base = g[:start]
        # SketchUp menggabungkan titik yang hampir sama (toleransi model).
        # Pakai index yang dikembalikan add_point, jangan asumsi urutan.
        index_map = Array.new(g[:count])
        g[:count].times do |i|
          v = data[:verts][base + i]
          index_map[i] = mesh.add_point(
            ::Geom::Point3d.new(v[0].mm, v[1].mm, v[2].mm)
          )
        end
        data[:polys].each do |fc|
          next unless fc[0] >= base && fc[0] < base + g[:count]
          idx = fc.map { |i| index_map[i - base] }
          if idx.any? { |q| q.to_i <= 0 }
            raise "titik tidak masuk mesh di #{g[:name]}: #{fc.inspect}"
          end
          ok = mesh.add_polygon(*idx)
          raise "add_polygon gagal di #{g[:name]}" if ok.to_i.zero?
        end
        grp.entities.add_faces_from_mesh(mesh, ::Geom::PolygonMesh::AUTO_SOFTEN)
        grp.material = material_for(model, g)
      end
      p = data[:meta]
      fl = data[:flange]
      attr = 'chiisa_checkvalve'
      cdef.set_attribute(attr, 'part', name)
      if data[:type] == :wafer
        cdef.set_attribute(attr, 'type', 'wafer dual plate')
        cdef.set_attribute(attr, 'dn', data[:dn])
        cdef.set_attribute(attr, 'standard',
                           'KITZ iron wafer check valve, EN 1092-1 PN16')
        cdef.set_attribute(attr, 'seat', WAFER_SEATS[data[:seat]][:label])
        cdef.set_attribute(attr, 'face_to_face_mm', p[:l])
        cdef.set_attribute(attr, 'body_od_mm', p[:d_od])
        cdef.set_attribute(attr, 'bore_mm', p[:d])
        cdef.set_attribute(attr, 'seat_bore_mm', p[:d1])
        cdef.set_attribute(attr, 'height_mm',
                           (2.0 * data[:params][:z_top]).round(2))
        cdef.set_attribute(attr, 'disc_tilt_deg', data[:params][:tilt])
      else
        cdef.set_attribute(attr, 'type', 'swing')
        cdef.set_attribute(attr, 'dn', data[:dn])
        if data[:std].to_s == 'ansi'
          cdef.set_attribute(attr, 'standard',
                             'Mueller Form 12855, ANSI B16.1 Class 125')
          cdef.set_attribute(attr, 'mass_catalog_kg', p[:wt])
        else
          cdef.set_attribute(attr, 'standard',
                             'Mueller Form 12855, EN 1092-1 PN10')
        end
        cdef.set_attribute(attr, 'flange_od_mm', fl[:od])
        cdef.set_attribute(attr, 'flange_bcd_mm', fl[:bcd])
        cdef.set_attribute(attr, 'bore_mm', p[:k])
        cdef.set_attribute(attr, 'face_to_face_mm', p[:ff])
        cdef.set_attribute(attr, 'height_mm', p[:d])
      end
      cdef.set_attribute(attr, 'mass_kg', data[:mass].round(3))
      cdef.set_attribute(attr, 'version', VERSION)
      cdef
    end

    def material_for(model, g)
      name = if g[:name] == 'seat'
               format('Chiisa Check Valve Seat %06X', g[:color])
             else
               "Chiisa Check Valve #{g[:name].split('_').map { |s| s.capitalize }.join(' ')}"
             end
      mat = model.materials[name] || model.materials.add(name)
      c = g[:color]
      mat.color = Sketchup::Color.new((c >> 16) & 255, (c >> 8) & 255, c & 255)
      mat
    end

    def self_test
      lines = []
      good = 0
      bad = 0
      [['ansi', 'ANSI'], ['pn10', 'PN10']].each do |std, label|
        SIZES.keys.sort.each do |dn|
          p = SIZES[dn]
          begin
            data = Builder.build(dn, std)
            fl = data[:flange]
            lo, hi = Builder.bbox(data)
            xlen = hi[0] - lo[0]
            ylen = hi[1] - lo[1]
            zlen = hi[2] - lo[2]
            yexp = [p[:h].to_f, fl[:od].to_f].max
            zexp = p[:d] + [p[:e].to_f, fl[:od] / 2.0].max
            err = (data[:mass] - p[:wt]) / p[:wt] * 100.0
            ok = (xlen - p[:ff]).abs < 0.01 &&
                 (ylen - yexp).abs < 0.01 &&
                 (zlen - zexp).abs < 0.01 &&
                 (std == 'ansi' ? err.abs < 2.0 : err.abs < 10.0)
            ok ? good += 1 : bad += 1
            lines << format('%s SCV %s DN%-3d %6.1f x %6.1f x %6.1f  %6.1f kg (%+.1f%%)',
                            ok ? 'OK ' : 'BAD', label, dn, xlen, ylen, zlen,
                            data[:mass], err)
          rescue StandardError => e
            bad += 1
            lines << "BAD SCV #{label} DN#{dn} - #{e.class}: #{e.message}"
          end
        end
      end
      WAFER_SEATS.keys.each do |seat|
        WAFER.keys.sort.each do |dn|
          p = WAFER[dn]
          begin
            data = Builder.build_wafer(dn, seat)
            lo, hi = Builder.bbox(data)
            xlen = hi[0] - lo[0]
            ylen = hi[1] - lo[1]
            zlen = hi[2] - lo[2]
            zexp = 2.0 * data[:params][:z_top]
            ok = (xlen - p[:l]).abs < 0.01 &&
                 (ylen - p[:d_od]).abs < 0.01 &&
                 (zlen - zexp).abs < 0.01 &&
                 data[:mass] > 0.0
            ok ? good += 1 : bad += 1
            lines << format('%s WCV %-4s DN%-3d %6.1f x %6.1f x %6.1f  %6.2f kg (est)',
                            ok ? 'OK ' : 'BAD',
                            WAFER_SEATS[seat][:label], dn, xlen, ylen, zlen,
                            data[:mass])
          rescue StandardError => e
            bad += 1
            lines << "BAD WCV #{seat} DN#{dn} - #{e.class}: #{e.message}"
          end
        end
      end
      UI.messagebox("Chiisa Check Valve #{VERSION} - Self Test\n" \
                    "#{good} lulus, #{bad} gagal\n\n" + lines.join("\n"))
    end

    def about
      UI.messagebox("Chiisa Check Valve #{VERSION}\n\n" \
                    "Generator check valve untuk SketchUp:\n" \
                    "- Swing check, Mueller Form 12855 Rev 01/18\n" \
                    "  ANSI B16.1 Class 125 / EN 1092-1 PN10, DN50-DN400\n" \
                    "- Wafer dual plate, KITZ PN16FWNBM/FWNBME\n" \
                    "  EN 1092-1 PN16, DN50-DN300, seat NBR/EPDM\n\n" \
                    'Geometri aproksimasi untuk layout. Berat swing ANSI ' \
                    'dikalibrasi ke katalog; berat PN10 dan wafer adalah ' \
                    'estimasi. Bukan gambar manufaktur.')
    end
  end
end

unless file_loaded?(__FILE__)
  icon_dir = File.join(File.dirname(__FILE__), 'icons')

  cmd = UI::Command.new('Chiisa Check Valve') { Chiisa::CheckValve::Dialog.show }
  cmd.menu_text = 'Buat Check Valve...'
  cmd.tooltip = 'Buat swing / wafer check valve'
  cmd.status_bar_text = 'Buat check valve: swing DN50-DN400 atau wafer DN50-DN300'
  cmd.small_icon = File.join(icon_dir, 'checkvalve24.png')
  cmd.large_icon = File.join(icon_dir, 'checkvalve32.png')

  begin
    tb = UI::Toolbar.new('Chiisa Check Valve')
    tb.add_item(cmd)
    tb.restore
    tb.show
  rescue StandardError => e
    puts "Chiisa Check Valve: toolbar gagal (#{e.message}), menu tetap dipasang."
  end

  menu = UI.menu('Extensions')
  sub = menu.add_submenu('Chiisa Check Valve')
  sub.add_item('Buat Check Valve...') { Chiisa::CheckValve::Dialog.show }
  sub.add_item('Self Test') { Chiisa::CheckValve.self_test }
  sub.add_item('Tentang') { Chiisa::CheckValve.about }

  file_loaded(__FILE__)
end
