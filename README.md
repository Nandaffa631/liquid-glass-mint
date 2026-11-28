# Liquid Glass desktop: panduan pemakaian

Linux Mint 22.3 Cinnamon kamu sekarang punya tampilan bergaya macOS / iOS Liquid Glass. Semuanya dipasang di level user, di atas instalasi yang sudah ada: tidak ada reinstall, desktop environment, kernel, maupun driver yang diganti. Detail setiap perubahan ada di [CHANGELOG.md](CHANGELOG.md).

## Isi setup ini

| Bagian | Isinya | Dibuat dari |
|---|---|---|
| Kaca blur | Panel, menu, OSD, dan tooltip dengan efek Liquid Glass (dinamis) | Blur Cinnamon 2.7.1 (Spices) |
| Top bar | Pil kaca melayang di tengah atas: menu, jam, ikon status. Jendela maximize tetap di bawahnya | Panel Cinnamon + Centered Cinnamon Dock + Mac Dock FX |
| Lock screen | Kolom password berbentuk pil kaca, foto profil bulat, tombol kaca, jam besar dengan font Inter | `~/.config/gtk-3.0/gtk.css` (khusus lock screen), setting screensaver |
| Satu gaya kaca | Dock, top bar, menu, Control Center, notifikasi, OSD, dan tooltip memakai kaca, garis cahaya, sudut, dan bayangan yang sama | `theme/liquidglass-overrides.css`, Blur Cinnamon |
| Dock | Dock melayang di tengah bawah, otomatis sembunyi saat ada jendela maximized/fullscreen. Saat dipanggil (sentuh tepi bawah layar), seluruh dock naik dari bawah dengan sedikit pantulan | Centered Cinnamon Dock 1.2 + **patch kita** |
| Efek dock | Magnification ala macOS (ikon membesar ke atas, tetangganya bergeser), ikon memantul saat app dibuka, animasi pop-up saat dock muncul, tombol StandBy/Sleep di dialog power | **Mac Dock FX** (`extensions/mac-dock-fx@liquid-glass`, buatan sendiri) |
| Tema | **Light dan Dark**. App dan jendela: MacTahoe-Light / MacTahoe-Dark (gaya macOS Tahoe). Panel: `LiquidGlass-Light` / `LiquidGlass-Dark` | MacTahoe-gtk-theme, `theme/liquidglass-overrides*.css`, `glass-appearance` |
| Jendela | Sudut membulat 12 px + bayangan, wobbly windows, tombol traffic-light di kiri (urutan macOS) | Rounded Corners 1.0.2, Compiz Windows Effect |
| Kursor | Kursor ala macOS | WhiteSur-cursors |
| Ikon | Ikon aplikasi dan status ala macOS (Finder, App Store, dan lainnya) | WhiteSur-dark icon theme |
| Spotlight | **Super+Space** membuka menu dengan kolom pencarian langsung aktif | Hotkey menu Cinnamon |
| Alt+Tab | Deretan ikon app di atas kaca, seperti macOS | Switcher Cinnamon (`icons`) + tema |
| Control Center | Wi-Fi, Do Not Disturb, Night Light, Gaming Mode, Microphone, Appearance (light/dark), Screenshot, Display, Wallpaper, Settings, volume | **Control Center** (`applets/control-center@liquid-glass`, buatan sendiri) |
| StandBy | Jam layar penuh dengan 6 gaya (Liquid Glass, Widgets kaca: kalender, musik yang diputar, CPU/RAM/GPU; Glass Dial, Analog, Bold, Aurora). Muncul sendiri setelah 15 menit tidak dipakai; setelah 1 jam PC **sleep** sungguhan | `glass-standby`, `glass-idle` (buatan sendiri) |
| Widget desktop | Jam, kalender, sistem (CPU, RAM, suhu GPU/CPU, disk), musik yang diputar dengan tombol kontrol. Atur posisinya di app **Widgets** (menu, dock, atau klik kanan widget → Edit widgets…). Kaca, ikut mode terang/gelap, jalan di dalam Cinnamon (tidak menambah proses) | **Glass Widgets** (`desklets/glass-widgets@liquid-glass`, buatan sendiri) |
| Gaming | Efek berat otomatis mati saat game jalan lewat GameMode; dock tidak muncul di atas game fullscreen | `glass-profile` + `~/.config/gamemode.ini` |
| Steam | Steam (apt), driver Vulkan 32-bit, RaceRoom sudah dipindah ke library Linux | Ubuntu multiverse |
| Musik | **Nuclear**: cari lagu atau artis, buat playlist, tanpa iklan. Terhubung ke kontrol media sistem | Nuclear 1.56.4 |
| LocalSend | Kirim file ke/dari HP atau PC lain di jaringan yang sama, mirip AirDrop | LocalSend 1.19.0 |
| OpenCode | AI coding agent: `opencode` di terminal (v2.4.2) dan app **OpenCode** di menu | opencode.ai |

## Pemakaian sehari-hari

- **Shortcut keyboard**:

  | Tombol | Fungsi |
  |---|---|
  | Super | Buka menu aplikasi |
  | Super+Space | Cari aplikasi (gaya Spotlight) |
  | **Super+D** | **Sama persis dengan tombol "Show the desktop" di ujung kanan top bar**: semua jendela turun ke desktop kosong. Tekan lagi untuk mengembalikan jendela |

  Ctrl+Alt+Esc **bukan** shortcut harian. Itu tombol darurat untuk me-restart Cinnamon kalau tampilan macet (lihat "Kalau ada masalah").

- **Gaya kaca**: `glass-preset ziuus` (pembiasan di tepi lebih kuat dan ada pecahan warna, aktif sekarang) atau `glass-preset classic` (gaya sebelumnya).
- **Mode terang / gelap**: tombol **Appearance** di Control Center, atau `glass-appearance light`, `glass-appearance dark`, `glass-appearance toggle` dari terminal. Semua ikut berganti: app, jendela, panel, dock, menu, notifikasi, dan warna kaca blur. Lock screen tetap gelap.
- **StandBy dan Sleep**:
  - **Dialog power** (menu → tombol power): Cancel · **StandBy** · **Sleep** · Restart · Shut Down.
  - **StandBy** (Control Center atau menu → StandBy): jam layar penuh. Panah kiri/kanan atau scroll untuk ganti gaya jam; tombol lain, klik, atau gerakkan mouse untuk keluar.
  - **Sleep** (Control Center), sama dengan **Suspend** di dialog power (Linux menyebut Sleep-nya "Suspend"): PC benar-benar tidur seperti di Windows. Tekan tombol keyboard untuk membangunkan, lalu masukkan password di lock screen.
  - Otomatis: 15 menit tidak dipakai → StandBy; 1 jam → Sleep. Tidak terjadi saat menonton video, main game, ada jendela fullscreen, Gaming Mode nyala, atau Steam sedang download. Waktunya bisa diubah di `~/.config/glass-standby/config.json`. Penahan sleep dari aplikasi Claude desktop diabaikan (`ignore_inhibitors`), jadi PC tetap sleep walau Claude terbuka.
- **Control Center**: ikon dua toggle di pojok kanan atas. Semua tombol di dalamnya kontrol asli, bukan hiasan. Bluetooth dan brightness sengaja tidak ada: PC ini tidak punya Bluetooth, dan monitor desktop tidak bisa diatur brightness-nya dari sini.
- **Gaming Mode**:
  - Nyala otomatis untuk game yang dijalankan dengan `gamemoderun %command%` (launch option di Steam).
  - Untuk game lain (misalnya Minecraft Java), nyalakan manual dari Control Center, dan matikan lagi setelah selesai main.
  - Selama Gaming Mode nyala: blur, sudut membulat, dan animasi jendela mati; game fullscreen jalan tanpa compositor; dock tidak akan muncul.
- **Dari terminal**: `glass-profile status`, `glass-profile gaming`, `glass-profile daily`.

## Main game di Steam (Proton)

1. Klik kanan game → **Properties → Compatibility** → centang *Force the use of a specific Steam Play compatibility tool* → pilih **Proton Experimental**. Kalau game-nya bermasalah, coba Proton versi stable.
2. Di **General → Launch Options**, isi `gamemoderun %command%`.
3. Untuk cek kecocokan game: https://www.protondb.com.

Game dengan anti-cheat EA Javelin (misalnya skate.) tidak jalan di Linux.

## Kalau ada masalah

| Masalah | Solusi |
|---|---|
| Desktop hang atau tampilannya aneh | **Ctrl+Alt+Esc** untuk restart Cinnamon. Jendela tetap terbuka |
| Cinnamon crash dan masuk "fallback mode" | Klik **Yes / Restart Cinnamon** di dialognya |
| Ingin mematikan efek dock | Menu → Extensions → matikan *Mac Dock FX* |
| Ingin mematikan Wobbly | Matikan di Extensions, lalu **langsung** tekan Ctrl+Alt+Esc. Jangan dibiarkan tanpa restart: dulu ini pernah bikin Cinnamon crash |
| Dock muncul lagi di atas game | Pastikan game fullscreen sungguhan, atau nyalakan Gaming Mode |
| Dock cuma muncul/fade tanpa naik dari bawah | Auto-hide bawaan panel kemungkinan dinyalakan lagi dari Panel settings. Jalankan `gsettings set org.cinnamon panels-autohide "['1:false', '2:false']"` (dock sudah mengatur sembunyi sendiri). `phase6-verify.sh` juga mengecek ini |
| Kipas GPU kencang setelah bangun dari sleep | Seharusnya sudah ditangani hook `/usr/lib/systemd/system-sleep/liquid-glass-gpu-fan`. Cek: `journalctl -b -t liquid-glass-gpu-fan` |
| Suspend/Sleep tidak jalan (layar hitam sebentar lalu kembali) | Biasanya ada perangkat yang menolak tidur. Cek `journalctl -b | grep -i "failed to suspend"`. Disk Seagate rusak (ST9500325AS) sudah diabaikan lewat `/etc/udev/rules.d/90-liquid-glass-ignore-dead-disk.rules` |
| Efek dock hilang setelah dock di-update dari Spices | Update menimpa patch kita. Salin `extensions/centered-cinnamon-dock-patched.js` ke `~/.local/share/cinnamon/extensions/centered-cinnamon-dock@mostlynick3/6.4/extension.js`, lalu Ctrl+Alt+Esc |

## RAM

Desktop saat idle (tanpa aplikasi) sekitar **1,9 GB**. Yang besar adalah aplikasinya: Firefox (~2,3 GB dengan YouTube) dan Claude desktop (~2,2 GB). Layanan yang tidak dipakai PC ini sudah dimatikan (Bluetooth, gesture touchpad, pencari printer jaringan, dll.). Printer tetap bisa dipakai karena layanannya menyala saat dibutuhkan. Untuk mengembalikan semuanya: `bash ~/liquid-glass-project/scripts/stage26-ram-trim-rollback.sh`.

## Kembali ke kondisi semula

Ada tiga level, dari yang paling ringan:

1. **Per bagian**: setiap baris di [CHANGELOG.md](CHANGELOG.md) punya kolom *Rollback* sendiri.
2. **Semua setting desktop**: pakai backup di `backup/stage0-20261126-175933/`. Perintah lengkapnya ada di bagian akhir CHANGELOG ("Restore commands for the Stage 0 backup").
3. **Seluruh sistem**: restore snapshot Timeshift `2026-11-26_18-01-02` (sebelum semua perubahan) atau `2026-11-26_18-44-15` (sebelum Steam).

Folder backup tidak pernah dihapus otomatis.

## Peta folder

| Path | Isi |
|---|---|
| `CHANGELOG.md` | Semua perubahan, dengan cara rollback tiap perubahan |
| `INVENTORY.md` | Daftar semua komponen: versi, sumber, lokasi, dan yang sengaja tidak dipasang |
| `PHASE2_DESIGN.md` | Desain dan alasan memilih komponen |
| `scripts/` | Semua script yang dipakai, termasuk `phase6-verify.sh` untuk cek kesehatan setup |
| `extensions/`, `applets/`, `theme/` | Source buatan sendiri dan salinan patch dock |
| `backup/` | Backup sebelum setiap tahap |
| `reports/` | Hasil pengecekan |
| `screenshots/` | Screenshot hasil pengujian |

Untuk cek ulang kapan saja (hanya membaca, tidak mengubah apa pun):

```bash
bash ~/liquid-glass-project/scripts/phase6-verify.sh
```
