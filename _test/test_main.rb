# encoding: UTF-8
# Uji headless main.rb (komponen ANSI + PN10) + isi dialog.
$LOAD_PATH.unshift(File.join(__dir__, 'stub_lib'))
require 'sketchup'

SRC = File.expand_path('../chiisa_checkvalve', __dir__)
require File.join(SRC, 'main')

C = Chiisa::CheckValve
$pass = 0
$fail = 0

def ok(name, cond, detail = '')
  if cond
    $pass += 1
    puts format('  ok   %-44s %s', name, detail)
  else
    $fail += 1
    puts format('  FAIL %-44s %s', name, detail)
  end
end

model = Sketchup.active_model

puts '== generate DN200 ANSI =='
res = C.generate(200)
ok('generate mengembalikan hasil', res.is_a?(Hash) && res[:ok])
ok('operasi di-commit', model.ops.include?([:commit]))
ok('tidak ada abort', !model.ops.include?([:abort]))
ok('definisi komponen dibuat', model.definitions.list.length == 1,
   model.definitions.list.map(&:name).inspect)

cdef = model.definitions['SCV DN200 ANSI 125']
ok('nama definisi ANSI', !cdef.nil?)
ok('jumlah bagian 13', cdef.entities.groups.length == 13,
   cdef.entities.groups.length.to_s)
ok('semua bagian bernama', cdef.entities.groups.all? { |g| g.name && !g.name.empty? })
ok('semua bagian bermaterial', cdef.entities.groups.all? { |g| !g.material.nil? })
ok('atribut dn', cdef.get_attribute('chiisa_checkvalve', 'dn') == 200)
ok('atribut face-to-face', cdef.get_attribute('chiisa_checkvalve', 'face_to_face_mm') == 495)
ok('atribut bore', cdef.get_attribute('chiisa_checkvalve', 'bore_mm') == 200)
ok('atribut flange OD ANSI', cdef.get_attribute('chiisa_checkvalve', 'flange_od_mm') == 342)
ok('atribut massa katalog', cdef.get_attribute('chiisa_checkvalve', 'mass_catalog_kg') == 123.4)
ok('atribut tipe swing', cdef.get_attribute('chiisa_checkvalve', 'type') == 'swing')
ok('atribut versi', cdef.get_attribute('chiisa_checkvalve', 'version') == '0.2.0')
ok('instance ditambahkan', model.active_entities.instances.length == 1)
ok('instance terseleksi', model.selection.items.length == 1)

puts "\n== generate ulang ANSI (pakai definisi yang sama) =="
C.generate(200)
ok('definisi tidak dobel', model.definitions.list.length == 1,
   model.definitions.list.length.to_s)
ok('instance jadi 2', model.active_entities.instances.length == 2)

puts "\n== generate DN200 PN10 =="
res = C.generate(200, 'pn10')
ok('generate PN10 ok', res.is_a?(Hash) && res[:ok])
pdef = model.definitions['SCV DN200 PN10']
ok('nama definisi PN10', !pdef.nil?)
ok('PN10 definisi terpisah', model.definitions.list.length == 2)
ok('PN10 jumlah bagian 13', pdef.entities.groups.length == 13)
ok('PN10 flange OD 340', pdef.get_attribute('chiisa_checkvalve', 'flange_od_mm') == 340)
ok('PN10 BCD 295', pdef.get_attribute('chiisa_checkvalve', 'flange_bcd_mm') == 295)
std = pdef.get_attribute('chiisa_checkvalve', 'standard').to_s
ok('PN10 standard EN 1092-1', std.include?('PN10') && std.include?('1092'))
ok('PN10 tanpa massa katalog',
   pdef.get_attribute('chiisa_checkvalve', 'mass_catalog_kg').nil?)
pm = pdef.get_attribute('chiisa_checkvalve', 'mass_kg')
ok('PN10 massa estimasi wajar', pm.is_a?(Numeric) && pm > 115 && pm < 128, pm.to_s)

puts "\n== ukuran lain =="
C.generate(50, 'pn10')
d50 = model.definitions['SCV DN50 PN10']
ok('DN50 PN10 dibuat', !d50.nil?)
ok('DN50 PN10 flange OD 165', d50.get_attribute('chiisa_checkvalve', 'flange_od_mm') == 165)
ok('DN50 PN10 face-to-face 203', d50.get_attribute('chiisa_checkvalve', 'face_to_face_mm') == 203)

puts "\n== wafer dual plate DN200 =="
res = C.generate_wafer(200, 'nbr')
ok('generate wafer ok', res.is_a?(Hash) && res[:ok])
wdef = model.definitions['WCV DN200 PN16 NBR']
ok('nama definisi wafer', !wdef.nil?,
   model.definitions.list.map(&:name).inspect)
ok('wafer 7 bagian', wdef.entities.groups.length == 7,
   wdef.entities.groups.length.to_s)
ok('wafer bagian bernama', wdef.entities.groups.all? { |g| g.name && !g.name.empty? })
ok('wafer atribut tipe', wdef.get_attribute('chiisa_checkvalve', 'type') == 'wafer dual plate')
ok('wafer atribut seat', wdef.get_attribute('chiisa_checkvalve', 'seat') == 'NBR')
ok('wafer face-to-face 95', wdef.get_attribute('chiisa_checkvalve', 'face_to_face_mm') == 95)
ok('wafer body OD 275', wdef.get_attribute('chiisa_checkvalve', 'body_od_mm') == 275)
ok('wafer bore 207', wdef.get_attribute('chiisa_checkvalve', 'bore_mm') == 207)
ok('wafer bore logam 219', wdef.get_attribute('chiisa_checkvalve', 'seat_bore_mm') == 219)
ok('wafer tilt 15', wdef.get_attribute('chiisa_checkvalve', 'disc_tilt_deg') == 15)
wm = wdef.get_attribute('chiisa_checkvalve', 'mass_kg')
ok('wafer massa wajar', wm.is_a?(Numeric) && wm > 15 && wm < 21, wm.to_s)
ok('wafer tanpa massa katalog',
   wdef.get_attribute('chiisa_checkvalve', 'mass_catalog_kg').nil?)

puts "\n== wafer EPDM DN125 =="
C.generate_wafer(125, 'epdm')
edef = model.definitions['WCV DN125 PN16 EPDM']
ok('nama definisi EPDM', !edef.nil?)
ok('definisi EPDM terpisah', edef != wdef)
ok('DN125 ada di wafer', edef.get_attribute('chiisa_checkvalve', 'dn') == 125)
ok('DN125 face-to-face 70', edef.get_attribute('chiisa_checkvalve', 'face_to_face_mm') == 70)
ok('DN125 body OD 194', edef.get_attribute('chiisa_checkvalve', 'body_od_mm') == 194)
ok('EPDM lebih ringan dari NBR',
   Chiisa::CheckValve::Builder.build_wafer(125, 'epdm')[:mass] <
   Chiisa::CheckValve::Builder.build_wafer(125, 'nbr')[:mass])

puts "\n== self test & dialog =="
C.self_test
msg = UI.last_message.to_s
ok('self test 0 gagal', msg.include?('0 gagal'), msg.lines.first.to_s.strip)
ok('self test 38 baris', msg.lines.count { |l| l.start_with?('OK ') } == 38,
   msg.lines.count { |l| l.start_with?('OK ') }.to_s)
ok('self test ada baris WCV', msg.include?('WCV NBR'), '')
html = C::Dialog.html
ok('html callback generate', html.include?('sketchup.checkvalve_generate'))
ok('html callback close', html.include?('sketchup.checkvalve_close'))
ok('html opsi ANSI', html.include?('<option value="ansi">'))
ok('html opsi PN10', html.include?('<option value="pn10">'))
ok('html 19 ukuran (10+9)', html.scan(/"dn":/).length == 19,
   html.scan(/"dn":/).length.to_s)
ok('html data PN10', html.include?('"pn_od":340'))
ok('html default DN200', html.include?("'200'"))
ok('html opsi wafer', html.include?('<option value="wafer">'))

puts "\nRINGKASAN: #{$pass} lulus, #{$fail} gagal"
exit($fail.zero? ? 0 : 1)
