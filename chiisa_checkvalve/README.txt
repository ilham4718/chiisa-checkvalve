CHIISA CHECK VALVE v0.2.0
=========================
Generator check valve untuk SketchUp. Dua tipe:

1. SWING CHECK (Mueller)  - DN50-DN400
   Acuan: Mueller Co. International Data Sheet, Form 12855 Rev 01/18,
   halaman 2, tabel dimensi inci (mm).
   Flange: ANSI B16.1 Class 125 / B16.42 Class 150, atau EN 1092-1 PN10.

2. WAFER DUAL PLATE (KITZ) - DN50-DN300
   Acuan: KITZ data sheet "PN16 IRON WAFER CHECK VALVE",
   PN16FWNBM (seat NBR) / PN16FWNBME (seat EPDM), tabel Dimensions.
   End connection: wafer, diapit flange EN 1092-1 PN16 (tanpa lubang baut).

Satuan milimeter.

Cara pakai
----------
1. Restart SketchUp (plugin dimuat saat start).
2. Extensions > Chiisa Check Valve > Buat Check Valve...
   atau klik ikon Chiisa Check Valve di toolbar.
3. Pilih Tipe, lalu Ukuran.
   - Swing  : pilih standar flange ANSI 125 atau PN10.
   - Wafer  : pilih seat NBR atau EPDM.
4. Klik "Buat Check Valve".
   Valve dibuat sebagai COMPONENT di titik asal, aliran searah sumbu +X
   (inlet di -X), boss/plug menghadap +Z. Instance langsung terseleksi
   dan kamera zoom ke objek.
   Nama komponen:
     "SCV DN200 ANSI 125"   "SCV DN200 PN10"
     "WCV DN200 PN16 NBR"   "WCV DN125 PN16 EPDM"

Menu lain
---------
- Self Test   : cek geometri 10 ukuran swing x 2 standar + 9 ukuran wafer
                x 2 seat = 38 baris.
- Tentang     : info versi dan acuan.

Struktur komponen
-----------------
Swing (13 bagian):
  Body, Flange In, Flange Out, Neck, Cover, Eye, Studs, Seat Ring, Disc,
  Pin, Boss, Boss Drain, Plug.
Wafer (7 bagian):
  Body, Seat, Disc, Pin, Spring, Plug, Plug Drain.
Masing-masing bagian punya material sendiri.

Atribut komponen (bisa dibaca untuk BOM)
----------------------------------------
Swing:
  chiisa_checkvalve/type               swing
  chiisa_checkvalve/dn                 200
  chiisa_checkvalve/part               SCV DN200 PN10
  chiisa_checkvalve/standard           Mueller Form 12855, ...
  chiisa_checkvalve/bore_mm            200
  chiisa_checkvalve/face_to_face_mm    495
  chiisa_checkvalve/height_mm          314
  chiisa_checkvalve/flange_od_mm       340      (ANSI: 342)
  chiisa_checkvalve/flange_bcd_mm      295
  chiisa_checkvalve/mass_kg            121.15   (model)
  chiisa_checkvalve/mass_catalog_kg    123.4    (hanya versi ANSI)
Wafer:
  chiisa_checkvalve/type               wafer dual plate
  chiisa_checkvalve/dn                 200
  chiisa_checkvalve/part               WCV DN200 PN16 NBR
  chiisa_checkvalve/standard           KITZ iron wafer check valve, EN 1092-1 PN16
  chiisa_checkvalve/seat               NBR
  chiisa_checkvalve/face_to_face_mm    95
  chiisa_checkvalve/body_od_mm         275
  chiisa_checkvalve/bore_mm            207
  chiisa_checkvalve/seat_bore_mm       219
  chiisa_checkvalve/height_mm          324.8
  chiisa_checkvalve/disc_tilt_deg      15
  chiisa_checkvalve/mass_kg            17.93    (estimasi)
Semua:
  chiisa_checkvalve/version            0.2.0

WAFER DUAL PLATE - tabel
------------------------
Katalog hanya memberi L, D, d1, d. Massa TIDAK ada di katalog; angka di
bawah adalah estimasi dari volume mesh (besi 7,20 / karet NBR 1,30 /
EPDM 1,00 / CF8M 8,00 / SS 7,90 g/cm3).

  DN   L     D     d1    d     kg NBR   kg EPDM
  50   54    109   60    55     2,75     2,74
  65   54    129   73    68     3,77     3,76
  80   57    144   89    82     4,56     4,54
  100  64    164   114   112    5,61     5,60
  125  70    194   141   134    8,06     8,02
  150  76    220   168   163   10,15    10,11
  200  95    275   219   207   17,93    17,81
  250  108   331   273   263   26,69    26,54
  300  143   386   324   305   44,60    44,18

Tafsiran d1 dan d (ASUMSI model)
  Katalog hanya menulis dua diameter tanpa keterangan posisi.
  Dipakai: d1 = bore logam bodi (dudukan karet divulkanisir),
           d  = bore bersih setelah lapisan karet.
  Selisih (d1-d)/2 = tebal karet: 2,5 mm (DN50-DN65), 3,5 (DN80),
  1,0 (DN100), 3,5 (DN125), 2,5 (DN150), 6,0 (DN200), 5,0 (DN250),
  9,5 (DN300). DN100 sangat tipis; kalau gambar kerja menunjukkan arti
  lain, angka ini yang harus dikoreksi lebih dulu.

Geometri wafer yang dimodelkan
  - Bodi: ring OD D, panjang L, bore d1, boss atas+bawah (pin & plug).
  - Seat: karet vulkanis, liner di bore dari d1 ke d, muka masuk 0,2 mm
    (face-to-face tetap L).
  - Disc: dua plat setengah lingkaran (segment), tebal 0,05 d (min 4 mm),
    clearance 1 mm ke liner, dibuka 15 derajat.
  - Pin: vertikal di tengah bore, diameter 0,045 d (min 8 mm).
  - Spring: dua koil 3 lilitan di ujung plat (skematis).
  - Plug atas + drain bawah: hex head, ukuran sama.

SWING CHECK - kalibrasi massa ANSI
----------------------------------
Tebal dinding body hasil fit ke berat katalog (selisih < 2%):
  DN    dinding   massa model   katalog   selisih
  50     12,0 mm     12,50 kg     12,7     -1,6%
  65     12,0 mm     17,38 kg     17,7     -1,8%
  80     13,3 mm     22,38 kg     22,7     -1,4%
  100    12,1 mm     33,40 kg     34,0     -1,8%
  150    49,4 mm     86,80 kg     86,6     +0,2%
  200    21,2 mm    123,42 kg    123,4      0,0%
  250    22,3 mm    198,93 kg    197,8     +0,6%
  300    23,3 mm    298,75 kg    297,6     +0,4%
  350    37,9 mm    439,81 kg    436,4     +0,8%
  400    39,6 mm    591,86 kg    586,9     +0,8%

Flange PN10 (EN 1092-1 / DIN 2501-1)
------------------------------------
  DN    OD     BCD    baut      tebal   sumber
  50    165    125    4 x 18    18      katalog
  65    185    145    4 x 18    18      katalog
  80    200    160    8 x 18    20      katalog
  100   220    180    8 x 18    20      katalog
  150   285    240    8 x 22    22      katalog
  200   340    295    8 x 22    24      katalog
  250   395    350    12 x 22   26      katalog
  300   445    400    12 x 22   26      katalog
  350   505    460    16 x 22   26      standar
  400   565    515    16 x 26   26      standar

Sumber katalog: Fluid-Tec Flanges Master Catalog hal. 33 (data katalog,
bukan teks standar). DN350/400 tidak ada di katalog; dipakai nilai
standar EN 1092-1 dan ditandai "standar" di dialog. Perlu verifikasi
bila akan dipakai untuk pengadaan.

Batas
-----
- Geometri aproksimasi untuk layout, BUKAN gambar manufaktur.
- Swing: body benda putar dengan tebal dinding seragam; dudukan (seat)
  dan disc tegak lurus sumbu, disc dimiringkan 15 derajat tetapi bidang
  dudukannya tidak ikut miring (tanpa boolean).
- Wafer: tanpa boolean sama sekali. Boss, seat, dan liner saling
  menembus (bukan solid tunggal). Bentuk dalam (plat, pegas, pin) adalah
  aproksimasi; katalog hanya mengikat L, D, d1, d.
- Wafer tidak punya lubang baut (memang wafer type).
- Baut cover swing 4 buah untuk DN50-DN200, 8 buah untuk DN250-DN400
  (asumsi).
- Massa per part hanya perkiraan; yang dikalibrasi hanya massa total
  swing ANSI.
- Material mengikuti data sheet (body cast iron A126 CL.B, disc CF8M,
  seat NBR/EPDM), tetapi tidak ada analisis kekuatan.

File
----
chiisa_checkvalve.rb            loader extension
chiisa_checkvalve/data.rb       tabel Mueller + PN10 + wafer KITZ
chiisa_checkvalve/plate_data.rb topologi triangulasi flange (dari Python)
chiisa_checkvalve/geom.rb       primitif mesh + pelat berlubang + helix
chiisa_checkvalve/builder.rb    build() swing + build_wafer()
chiisa_checkvalve/main.rb       menu, toolbar, komponen
chiisa_checkvalve/dialog.rb     panel tipe/ukuran/standar/seat
chiisa_checkvalve/icons/        ikon toolbar 24/32 px

Uji headless (Ruby)
-------------------
  ruby _test/test_builder.rb   1404 cek: 2 standar x 10 swing + 2 seat x
                               9 wafer (envelope, massa, paritas Python
                               < 1 ppm, mesh tertutup)
  ruby _test/test_main.rb      61 cek: komponen swing ANSI/PN10, wafer
                               NBR/EPDM, atribut, self test, dialog

Perubahan
---------
0.2.0 (2026-11-26)
- Tambah tipe WAFER DUAL PLATE KITZ PN16 (DN50-DN300, seat NBR/EPDM),
  termasuk DN125 yang tidak ada di seri swing.
- Dropdown Tipe di dialog; daftar ukuran, readout, dan atribut ikut tipe.
- Geometri wafer 7 bagian, tanpa boolean, massa estimasi.
- Primitif baru di geom.rb: extrude_yz (prisma konveks) dan helix.
- Uji 1404 + 61.

0.1.1 (2026-11-25)
- Tambah standar flange PN10 (EN 1092-1) untuk DN50-DN400.
- Atribut flange_bcd_mm; mass_catalog_kg hanya diisi untuk ANSI.
- PolygonMesh: pakai index hasil add_point (SketchUp menggabungkan titik
  berimpit) - memperbaiki "point index 226 out of range".

0.1.0 (2026-11-25)
- Rilis pertama: swing DN50-DN400, ANSI Class 125, 13 bagian, massa
  dikalibrasi ke berat katalog.
