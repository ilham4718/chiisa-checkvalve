# encoding: UTF-8
# Uji headless builder: envelope, massa, paritas dengan Python, mesh tertutup.
# Mencakup dua standar flange: ANSI 125 dan PN10.
require 'json'

HERE = File.dirname(File.expand_path(__FILE__))
SRC = File.join(HERE, '..', 'chiisa_checkvalve')
require File.join(SRC, 'data')
require File.join(SRC, 'plate_data')
require File.join(SRC, 'geom')
require File.join(SRC, 'builder')

include Chiisa::CheckValve

$ok = 0
$bad = 0
def check(name, cond, note = '')
  if cond
    $ok += 1
  else
    $bad += 1
    puts "FAIL #{name} #{note}"
  end
end

def closed?(polys)
  count = {}
  polys.each do |q|
    q.length.times do |i|
      a = q[i]
      b = q[(i + 1) % q.length]
      key = a < b ? "#{a}_#{b}" : "#{b}_#{a}"
      count[key] = (count[key] || 0) + 1
    end
  end
  count.each_value { |c| return false unless c == 2 }
  true
end

STDS = [['ansi', 'expected_check_dn%d.json', 'katalog'],
        ['pn10', 'expected_check_dn%d_pn10.json', 'estimasi']].freeze

STDS.each do |std, pattern, label|
  SIZES.keys.sort.each do |dn|
    p = SIZES[dn]
    d = Builder.build(dn, std)
    fl = d[:flange]
    lo, hi = Builder.bbox(d)
    xlen = hi[0] - lo[0]
    ylen = hi[1] - lo[1]
    zlen = hi[2] - lo[2]
    yexp = [p[:h].to_f, fl[:od].to_f].max
    zexp = p[:d] + [p[:e].to_f, fl[:od] / 2.0].max
    zlo = -[p[:e].to_f, fl[:od] / 2.0].max

    tag = "#{std} DN#{dn}"
    check("#{tag} ff", (xlen - p[:ff]).abs < 0.01, "(#{xlen.round(2)})")
    check("#{tag} lebar", (ylen - yexp).abs < 0.01, "(#{ylen.round(2)} vs #{yexp})")
    check("#{tag} tinggi", (zlen - zexp).abs < 0.01, "(#{zlen.round(2)} vs #{zexp})")
    check("#{tag} z bawah", (lo[2] - zlo).abs < 0.01, "(#{lo[2].round(2)} vs #{zlo})")

    err = (d[:mass] - p[:wt]) / p[:wt] * 100.0
    lim = std == 'ansi' ? 2.0 : 10.0
    check("#{tag} massa #{label}", err.abs < lim,
          "(#{d[:mass].round(2)} kg, #{err.round(2)}%)")

    exp_path = File.join(HERE, 'out', format(pattern, dn))
    if File.exist?(exp_path)
      exp = JSON.parse(File.read(exp_path))
      dm = (d[:mass] - exp['mass']).abs / exp['mass']
      check("#{tag} paritas massa", dm < 1.0e-6, "(#{(dm * 1e6).round(4)} ppm)")
      exp['groups'].each do |eg|
        g = d[:groups].find { |q| q[:name] == eg['name'] }
        if g.nil?
          check("#{tag} grup #{eg['name']}", false, 'tidak ada')
          next
        end
        rel = (g[:volume] - eg['vol']).abs / [eg['vol'], 1.0].max
        check("#{tag} vol #{eg['name']}", rel < 1.0e-6, rel.to_s)
      end
    end

    d[:groups].each do |g|
      base = g[:start]
      sv = d[:verts][base, g[:count]]
      sf = []
      d[:polys].each do |fc|
        next unless fc[0] >= base && fc[0] < base + g[:count]
        sf << fc.map { |i| i - base }
      end
      check("#{tag} #{g[:name]} tertutup", closed?(sf))
      check("#{tag} #{g[:name]} volume", g[:volume] > 0.0 && g[:volume].finite?)
    end
  end
end

WAFER_SEATS.keys.each do |seat|
  WAFER.keys.sort.each do |dn|
    p = WAFER[dn]
    d = Builder.build_wafer(dn, seat)
    lo, hi = Builder.bbox(d)
    tag = "wafer #{seat} DN#{dn}"

    check("#{tag} tipe", d[:type] == :wafer)
    check("#{tag} L", ((hi[0] - lo[0]) - p[:l]).abs < 0.01,
          (hi[0] - lo[0]).round(2).to_s)
    check("#{tag} D", ((hi[1] - lo[1]) - p[:d_od]).abs < 0.01,
          (hi[1] - lo[1]).round(2).to_s)
    check("#{tag} tinggi", ((hi[2] - lo[2]) - 2.0 * d[:params][:z_top]).abs < 0.01,
          (hi[2] - lo[2]).round(2).to_s)
    check("#{tag} simetris", (lo[1] + hi[1]).abs < 0.01 && (lo[2] + hi[2]).abs < 0.01,
          "#{lo[1].round(2)} .. #{hi[1].round(2)}")
    check("#{tag} massa", d[:mass] > 0.5 && d[:mass] < 200.0, d[:mass].round(2).to_s)

    exp_path = File.join(HERE, 'out', format('expected_wafer_dn%d_%s.json', dn, seat))
    if File.exist?(exp_path)
      exp = JSON.parse(File.read(exp_path))
      dm = (d[:mass] - exp['mass']).abs / exp['mass']
      check("#{tag} paritas massa", dm < 1.0e-6, "#{(dm * 1e6).round(4)} ppm")
      exp['groups'].each do |eg|
        g = d[:groups].find { |q| q[:name] == eg['name'] }
        if g.nil?
          check("#{tag} grup #{eg['name']}", false, 'tidak ada')
          next
        end
        rel = (g[:volume] - eg['vol']).abs / [eg['vol'], 1.0].max
        check("#{tag} vol #{eg['name']}", rel < 1.0e-6, rel.to_s)
      end
    else
      check("#{tag} file pembanding", false, exp_path)
    end

    d[:groups].each do |g|
      base = g[:start]
      sv = d[:verts][base, g[:count]]
      sf = []
      d[:polys].each do |fc|
        next unless fc[0] >= base && fc[0] < base + g[:count]
        sf << fc.map { |i| i - base }
      end
      check("#{tag} #{g[:name]} tertutup", closed?(sf))
      check("#{tag} #{g[:name]} volume", g[:volume] > 0.0 && g[:volume].finite?)
    end
  end
end

puts "HASIL: #{$ok} lulus, #{$bad} gagal"
exit($bad.zero? ? 0 : 1)
