# encoding: UTF-8
# Tabel Mueller Form 12855 Rev 01/18, halaman 2, kolom inci (mm).
# D = tinggi centerline ke puncak lifting eye, E = centerline ke bawah,
# ff = face-to-face, G = tebal flange, H = OD flange, J = bolt circle,
# K = bore, n = jumlah baut, hl = diameter lubang baut, wt = berat katalog.
# wall = tebal dinding body hasil kalibrasi massa (lihat README).

module Chiisa
  module CheckValve
    SIZES = {
      50  => { :inch => '2',     :d => 150, :e => 76,  :ff => 203, :g => 15,
               :h => 152, :j => 120, :k => 50,  :n => 4,  :hl => 19, :wt => 12.7,
               :wall => 11.97 },
      65  => { :inch => '2.1/2', :d => 160, :e => 89,  :ff => 216, :g => 17,
               :h => 177, :j => 139, :k => 65,  :n => 4,  :hl => 19, :wt => 17.7,
               :wall => 11.97 },
      80  => { :inch => '3',     :d => 187, :e => 95,  :ff => 242, :g => 19,
               :h => 190, :j => 152, :k => 80,  :n => 4,  :hl => 19, :wt => 22.7,
               :wall => 13.29 },
      100 => { :inch => '4',     :d => 203, :e => 114, :ff => 292, :g => 23,
               :h => 228, :j => 190, :k => 100, :n => 8,  :hl => 19, :wt => 34.0,
               :wall => 12.06 },
      150 => { :inch => '6',     :d => 269, :e => 139, :ff => 355, :g => 25,
               :h => 279, :j => 241, :k => 150, :n => 8,  :hl => 22, :wt => 86.6,
               :wall => 49.44 },
      200 => { :inch => '8',     :d => 314, :e => 171, :ff => 495, :g => 28,
               :h => 342, :j => 298, :k => 200, :n => 8,  :hl => 22, :wt => 123.4,
               :wall => 21.19 },
      250 => { :inch => '10',    :d => 373, :e => 203, :ff => 622, :g => 30,
               :h => 406, :j => 361, :k => 250, :n => 12, :hl => 25, :wt => 197.8,
               :wall => 22.28 },
      300 => { :inch => '12',    :d => 442, :e => 241, :ff => 701, :g => 31,
               :h => 482, :j => 431, :k => 300, :n => 12, :hl => 25, :wt => 297.6,
               :wall => 23.33 },
      350 => { :inch => '14',    :d => 531, :e => 266, :ff => 790, :g => 34,
               :h => 533, :j => 476, :k => 350, :n => 12, :hl => 28, :wt => 436.4,
               :wall => 37.86 },
      400 => { :inch => '16',    :d => 590, :e => 298, :ff => 917, :g => 36,
               :h => 596, :j => 539, :k => 400, :n => 16, :hl => 28, :wt => 586.9,
               :wall => 39.59 }
    }

    # Flange PN10 (EN 1092-1 / DIN 2501-1). DN50-DN300 dari Fluid-Tec
    # Flanges Master Catalog hal. 33 (data katalog). DN350/400 tidak ada di
    # katalog; dipakai nilai standar EN 1092-1, ditandai :src => 'std'.
    PN10 = {
      50  => { :od => 165, :bcd => 125, :n => 4,  :hole => 18, :thick => 18, :src => 'cat' },
      65  => { :od => 185, :bcd => 145, :n => 4,  :hole => 18, :thick => 18, :src => 'cat' },
      80  => { :od => 200, :bcd => 160, :n => 8,  :hole => 18, :thick => 20, :src => 'cat' },
      100 => { :od => 220, :bcd => 180, :n => 8,  :hole => 18, :thick => 20, :src => 'cat' },
      150 => { :od => 285, :bcd => 240, :n => 8,  :hole => 22, :thick => 22, :src => 'cat' },
      200 => { :od => 340, :bcd => 295, :n => 8,  :hole => 22, :thick => 24, :src => 'cat' },
      250 => { :od => 395, :bcd => 350, :n => 12, :hole => 22, :thick => 26, :src => 'cat' },
      300 => { :od => 445, :bcd => 400, :n => 12, :hole => 22, :thick => 26, :src => 'cat' },
      350 => { :od => 505, :bcd => 460, :n => 16, :hole => 22, :thick => 26, :src => 'std' },
      400 => { :od => 565, :bcd => 515, :n => 16, :hole => 26, :thick => 26, :src => 'std' }
    }

    # KITZ iron wafer check valve PN16, dual plate.
    # Sumber: data sheet KITZ "PN16 IRON WAFER CHECK VALVE"
    #         (PN16FWNBM seat NBR / PN16FWNBME seat EPDM), tabel Dimensions.
    # L  = face-to-face (panjang bodi)
    # D  = diameter luar bodi
    # d1 = bore logam bodi (dudukan karet divulkanisir)
    # d  = bore bersih setelah lapisan karet
    # Tafsiran d1/d adalah asumsi model: katalog hanya memberi dua diameter
    # tanpa keterangan posisi. Lihat README bagian "Batas".
    WAFER = {
      50  => { :nps => '2',     :l => 54,  :d_od => 109, :d1 => 60,  :d => 55 },
      65  => { :nps => '2.1/2', :l => 54,  :d_od => 129, :d1 => 73,  :d => 68 },
      80  => { :nps => '3',     :l => 57,  :d_od => 144, :d1 => 89,  :d => 82 },
      100 => { :nps => '4',     :l => 64,  :d_od => 164, :d1 => 114, :d => 112 },
      125 => { :nps => '5',     :l => 70,  :d_od => 194, :d1 => 141, :d => 134 },
      150 => { :nps => '6',     :l => 76,  :d_od => 220, :d1 => 168, :d => 163 },
      200 => { :nps => '8',     :l => 95,  :d_od => 275, :d1 => 219, :d => 207 },
      250 => { :nps => '10',    :l => 108, :d_od => 331, :d1 => 273, :d => 263 },
      300 => { :nps => '12',    :l => 143, :d_od => 386, :d1 => 324, :d => 305 }
    }

    WAFER_SEATS = {
      'nbr'  => { :label => 'NBR',  :color => 0x2B2B2B, :density => 1.30 },
      'epdm' => { :label => 'EPDM', :color => 0x343A34, :density => 1.00 }
    }

    WAFER_COLORS = {
      'body' => 0x2F6F9F, 'seat' => 0x2B2B2B, 'disc' => 0xB9C0C8,
      'pin' => 0xC9CED4, 'spring' => 0xD4D9DE,
      'plug' => 0xC9CED4, 'plug_drain' => 0xC9CED4
    }

    WAFER_DENSITY = {
      'body' => 7.20, 'disc' => 8.00, 'pin' => 7.90,
      'spring' => 7.90, 'plug' => 7.90, 'plug_drain' => 7.90
    }

    # Warna per bagian (RGB).
    COLORS = {
      'body' => 0x8A8F94, 'flange_in' => 0x8A8F94, 'flange_out' => 0x8A8F94,
      'neck' => 0x8A8F94, 'cover' => 0x8A8F94, 'eye' => 0x8A8F94,
      'disc' => 0x8A8F94, 'boss' => 0x8A8F94, 'boss_drain' => 0x8A8F94,
      'seat_ring' => 0xB08D57, 'pin' => 0xC9CED4,
      'studs' => 0xA8ADB3, 'plug' => 0xA8ADB3
    }

    # Massa jenis (g/cm3).
    DENSITY = {
      'body' => 7.20, 'flange_in' => 7.20, 'flange_out' => 7.20,
      'neck' => 7.20, 'cover' => 7.20, 'eye' => 7.20,
      'disc' => 7.20, 'boss' => 7.20, 'boss_drain' => 7.20,
      'seat_ring' => 8.80, 'pin' => 7.85,
      'studs' => 7.85, 'plug' => 7.85
    }

    module_function

    def sizes
      SIZES.keys.sort
    end

    def wafer_sizes
      WAFER.keys.sort
    end

    def size_data(dn)
      SIZES[dn.to_i]
    end

    def wafer_data(dn)
      WAFER[dn.to_i]
    end
  end
end
