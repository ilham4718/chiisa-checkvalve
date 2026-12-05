# encoding: UTF-8
# Panel HtmlDialog: pilih tipe (swing / wafer), ukuran, standar, seat.

require 'json'

module Chiisa
  module CheckValve
    module Dialog
      module_function

      # Massa wafer dihitung dari builder (geometri sama untuk NBR/EPDM,
      # hanya massa jenis seat yang beda), jadi tidak perlu dua kali build.
      def wafer_row(dn)
        p = WAFER[dn]
        d = Builder.build_wafer(dn, 'nbr')
        seat = d[:groups].find { |g| g[:name] == 'seat' }
        v_seat = seat[:volume]
        m_nbr = d[:mass]
        m_epdm = m_nbr +
                 v_seat / 1.0e6 * (WAFER_SEATS['epdm'][:density] -
                                   WAFER_SEATS['nbr'][:density])
        {
          'dn' => dn, 'nps' => p[:nps], 'l' => p[:l], 'od' => p[:d_od],
          'd1' => p[:d1], 'd' => p[:d],
          'h_total' => (2.0 * d[:params][:z_top]).round(1),
          'tilt' => d[:params][:tilt], 't_plate' => d[:params][:t_plate].round(1),
          'mass_nbr' => m_nbr.round(2), 'mass_epdm' => m_epdm.round(2)
        }
      end

      def data_json
        swing = SIZES.keys.sort.map do |dn|
          p = SIZES[dn]
          pn = PN10[dn]
          {
            'dn' => dn, 'inch' => p[:inch], 'd' => p[:d], 'e' => p[:e],
            'ff' => p[:ff], 'h' => p[:h], 'j' => p[:j], 'k' => p[:k],
            'n' => p[:n], 'hl' => p[:hl], 'g' => p[:g], 'wt' => p[:wt],
            'pn_od' => pn[:od], 'pn_bcd' => pn[:bcd], 'pn_n' => pn[:n],
            'pn_hole' => pn[:hole], 'pn_thick' => pn[:thick],
            'pn_src' => pn[:src]
          }
        end
        wafer = WAFER.keys.sort.map { |dn| wafer_row(dn) }
        JSON.generate('swing' => swing, 'wafer' => wafer)
      end

      def html
        <<HTML
<!DOCTYPE html>
<html><head><meta charset="utf-8">
<style>
  html,body { margin:0; padding:0; }
  body { font-family:"Segoe UI",Arial,sans-serif; font-size:12px;
         background:#f6f6f3; color:#222; padding:10px; }
  h1 { font-size:13px; margin:0 0 2px 0; font-weight:600; }
  .sub { color:#666; font-size:11px; margin-bottom:8px; }
  label { display:block; color:#666; font-size:10.5px; margin-top:8px; }
  select { width:100%; padding:5px; font-size:12px; }
  table { border-collapse:collapse; width:100%; margin-top:8px; }
  td { padding:3px 2px; border-bottom:1px solid #e4e4df; font-size:11.5px; }
  td.k { color:#666; width:52%; }
  td.v { text-align:right; font-variant-numeric:tabular-nums; }
  button { width:100%; padding:8px; font-size:12px; margin-top:9px;
           border-radius:4px; cursor:pointer; }
  #gen { background:#2f6f9f; color:#fff; border:1px solid #2a628d; }
  #close { background:#e9e9e5; border:1px solid #cfcfc9; }
  #status { margin-top:8px; font-size:11px; color:#444; min-height:30px;
            background:#fff; border:1px solid #e4e4df; border-radius:3px;
            padding:5px; }
  #status.err { color:#a33; }
  .note { color:#777; font-size:10.5px; margin-top:6px; }
  .warn { color:#a33; }
  .hide { display:none; }
</style></head>
<body>
<h1>Check Valve</h1>
<div class="sub">Mueller swing &middot; KITZ wafer dual plate</div>
<label>Tipe</label>
<select id="type">
  <option value="swing">Swing check (Mueller)</option>
  <option value="wafer">Wafer dual plate (KITZ)</option>
</select>
<label>Ukuran</label>
<select id="dn"></select>
<div id="box_std">
  <label>Standar flange</label>
  <select id="std">
    <option value="ansi">ANSI B16.1 Class 125</option>
    <option value="pn10">EN 1092-1 PN10</option>
  </select>
</div>
<div id="box_seat" class="hide">
  <label>Seat</label>
  <select id="seat">
    <option value="nbr">NBR (sampai 80 &deg;C)</option>
    <option value="epdm">EPDM (sampai 100 &deg;C)</option>
  </select>
</div>
<table><tbody id="rows"></tbody></table>
<button id="gen">Buat Check Valve</button>
<button id="close">Tutup</button>
<div id="status">Pilih tipe dan ukuran, lalu klik Buat Check Valve.</div>
<div class="note" id="note"></div>
<script>
  var DATA = #{data_json};
  var elType = document.getElementById('type');
  var elDn = document.getElementById('dn');
  var elStd = document.getElementById('std');
  var elSeat = document.getElementById('seat');

  function rowsFor(t) { return t === 'wafer' ? DATA.wafer : DATA.swing; }
  function row() {
    var arr = rowsFor(elType.value);
    var dn = parseInt(elDn.value, 10);
    for (var i = 0; i < arr.length; i++) { if (arr[i].dn === dn) { return arr[i]; } }
    return null;
  }

  function fillSizes() {
    var arr = rowsFor(elType.value);
    elDn.innerHTML = '';
    arr.forEach(function (r) {
      var o = document.createElement('option');
      o.value = r.dn;
      o.text = 'DN' + r.dn + '  (' + (r.inch || r.nps) + '")';
      elDn.appendChild(o);
    });
    var want = elType.value === 'wafer' ? '125' : '200';
    var has = arr.some(function (r) { return String(r.dn) === want; });
    elDn.value = has ? want : String(arr[0].dn);
  }

  function setRows(list) {
    var tb = document.getElementById('rows');
    tb.innerHTML = '';
    list.forEach(function (r) {
      var tr = document.createElement('tr');
      var a = document.createElement('td');
      a.className = 'k';
      a.textContent = r[0];
      var b = document.createElement('td');
      b.className = 'v' + (r[2] ? ' warn' : '');
      b.textContent = r[1];
      tr.appendChild(a);
      tr.appendChild(b);
      tb.appendChild(tr);
    });
  }

  function show() {
    var r = row();
    if (!r) { return; }
    var wafer = elType.value === 'wafer';
    document.getElementById('box_std').className = wafer ? 'hide' : '';
    document.getElementById('box_seat').className = wafer ? '' : 'hide';

    if (wafer) {
      var m = elSeat.value === 'epdm' ? r.mass_epdm : r.mass_nbr;
      var t = r.t_plate.toFixed(1);
      setRows([
        ['Bore (d)', r.d + ' mm'],
        ['Face-to-face (L)', r.l + ' mm'],
        ['Body OD (D)', r.od + ' mm'],
        ['Bore logam (d1)', r.d1 + ' mm'],
        ['Tinggi total', r.h_total.toFixed(1) + ' mm'],
        ['Plat', '2 buah, bukaan ' + r.tilt + '\\u00b0'],
        ['Tebal plat', t + ' mm'],
        ['Berat', m.toFixed(1) + ' kg (estimasi)', true]
      ]);
      document.getElementById('note').textContent =
        'Wafer diapit flange PN16, tanpa lubang baut. Berat estimasi dari volume.';
    } else {
      var pn = (elStd.value === 'pn10');
      var od = pn ? r.pn_od : r.h;
      var j = pn ? r.pn_bcd : r.j;
      var n = pn ? r.pn_n : r.n;
      var hl = pn ? r.pn_hole : r.hl;
      var ft = pn ? r.pn_thick : r.g;
      var tinggi = r.d + Math.max(r.e, od / 2.0);
      setRows([
        ['Bore (K)', r.k + ' mm'],
        ['Face-to-face (FF)', r.ff + ' mm'],
        ['Tinggi total', tinggi.toFixed(1) + ' mm'],
        ['Flange OD', od + ' mm'],
        ['Bolt circle', j + ' mm'],
        ['Baut', n + ' x ' + hl + ' mm'],
        ['Tebal flange', ft + ' mm'],
        ['Berat', pn ? r.wt.toFixed(1) + ' kg (ANSI, katalog)'
                     : r.wt.toFixed(1) + ' kg (katalog)']
      ]);
      document.getElementById('note').textContent = (pn && r.pn_src === 'std')
        ? 'PN10 DN350/400 memakai nilai standar EN 1092-1 (tidak ada di katalog).'
        : (pn ? 'PN10 memakai body yang sama; flange mengikuti EN 1092-1.'
              : 'Berat ANSI dikalibrasi ke katalog Mueller.');
    }
    statusIdle();
  }

  function setStatus(msg, ok) {
    var s = document.getElementById('status');
    s.textContent = msg;
    s.className = ok ? '' : 'err';
  }
  function statusIdle() {
    setStatus('Pilih ukuran, lalu klik Buat Check Valve.', true);
  }

  elType.onchange = function () { fillSizes(); show(); };
  elDn.onchange = show;
  elStd.onchange = show;
  elSeat.onchange = show;

  fillSizes();
  show();

  document.getElementById('gen').onclick = function () {
    var t = elType.value;
    setStatus('Membuat DN' + elDn.value + ' ' + t + '...', true);
    sketchup.checkvalve_generate(t, parseInt(elDn.value, 10),
                                 elStd.value, elSeat.value);
  };
  document.getElementById('close').onclick = function () {
    sketchup.checkvalve_close();
  };
</script>
</body></html>
HTML
      end

      def show
        if @dialog && @dialog.visible?
          @dialog.bring_to_front
          return @dialog
        end
        @dialog = UI::HtmlDialog.new(
          :dialog_title => 'Chiisa Check Valve',
          :preferences_key => 'chiisa_checkvalve_dialog',
          :scrollable => false,
          :resizable => false,
          :width => 340,
          :height => 600,
          :style => UI::HtmlDialog::STYLE_DIALOG
        )
        @dialog.set_html(html)
        @dialog.add_action_callback('checkvalve_generate') do |_ctx, type, dn, std, seat|
          begin
            res = if type.to_s == 'wafer'
                    Chiisa::CheckValve.generate_wafer(dn.to_i, seat.to_s)
                  else
                    Chiisa::CheckValve.generate(dn.to_i, std.to_s)
                  end
            @dialog.execute_script("setStatus(#{res[:message].inspect}, true);")
          rescue StandardError => e
            puts "Chiisa Check Valve: #{e.class}: #{e.message}"
            @dialog.execute_script("setStatus(#{('Gagal: ' + e.message).inspect}, false);")
          end
        end
        @dialog.add_action_callback('checkvalve_close') do |_ctx|
          @dialog.close
        end
        @dialog.show
        @dialog
      end
    end
  end
end
