# Chiisa Check Valve

Generator check valve: swing ANSI/PN10 dan wafer dual plate KITZ, DN50 sampai DN400.

| Item | Isi |
| --- | --- |
| Versi | 0.2.0 |
| SketchUp | 2020 |
| Paket | `dist/chiisa_checkvalve_v0.2.0.rbz` |

## Fungsi

- Swing check (Mueller) DN50-DN400, flange ANSI B16.1 Class 125 / B16.42 Class 150 atau EN 1092-1 PN10.
- Wafer dual plate (KITZ) DN50-DN300, seat NBR atau EPDM, diapit flange EN 1092-1 PN16.
- Tutup swing bisa diputar, dual plate dibuat dari pelat tanpa boolean.

## Cara pakai

1. Extensions > Chiisa Check Valve > Buat Check Valve.
2. Pilih tipe, lalu ukuran.
3. Klik Buat.

## Instalasi

1. Tutup SketchUp.
2. Extension Manager > Install Extension -> pilih `dist/chiisa_checkvalve_v0.2.0.rbz`.
3. Atau salin manual: `chiisa_checkvalve.rb` dan folder `chiisa_checkvalve/` ke `%APPDATA%\SketchUp\SketchUp 20XX\SketchUp\Plugins\`.

## Struktur

```text
chiisa_checkvalve.rb           # loader extension
chiisa_checkvalve/          # modul plugin + ikon
_test/                     # uji headless (tanpa SketchUp)
dist/                      # riwayat rbz
```

## Catatan

- Sumber: Mueller data sheet Form 12855 Rev 01/18 halaman 2, dan KITZ data sheet PN16FWNBM / PN16FWNBME.
- Ada uji headless di `_test/` (tabel + geometri murni).

## Lisensi

MIT, lihat [LICENSE](LICENSE). Bebas dipakai, diubah, dan dibagikan asal atribusi dipertahankan.

Plugin ini tidak resmi dan tidak berafiliasi dengan Trimble Inc. atau SketchUp. Merek dan data katalog yang disebut adalah milik pemiliknya masing-masing.
