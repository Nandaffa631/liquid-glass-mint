# Inventaris Liquid Glass desktop

Daftar semua yang terpasang untuk setup ini, beserta versi, sumber, lokasi, dan cara melepasnya. Status per 2026-11-28. Semua dipasang di level user (tanpa sudo), kecuali yang ditandai **sudo**.

Sistem dasar (tidak diubah): Linux Mint 22.3, Cinnamon 6.6.9 (X11), kernel 7.0.0-43, Mesa/AMDGPU untuk RX 580, layar DisplayPort 1366×768 @ 59,86 Hz (satu-satunya mode monitor ini).

## Extension Cinnamon (aktif)

| Nama | Versi | Sumber | Lokasi | Catatan |
|---|---|---|---|---|
| Blur Cinnamon | 2.7.1 | https://github.com/klangman/BlurCinnamon (Spices) | `~/.local/share/cinnamon/extensions/BlurCinnamon@klangman` | Kaca blur. Umum: Liquid Glass (type 10), tint putih 14 % (dark) / 58 % (light). Popup dan tooltip: Dual Kawase (type 8) |
| Centered Cinnamon Dock | 1.2 + **patch kita** | https://github.com/mostlynick3/centered-cinnamon-dock (Spices) | `…/extensions/centered-cinnamon-dock@mostlynick3` | Salinan patch: `extensions/centered-cinnamon-dock-patched.js`. Patch: tidak muncul di atas game, dock naik dari bawah, sudut 18/14 px, garis cahaya |
| Mac Dock FX | 1.10 | buatan sendiri, `extensions/mac-dock-fx@liquid-glass` | `…/extensions/mac-dock-fx@liquid-glass` | Magnification, ikon tajam, bounce, titik app, animasi menu, notifikasi, dan resize menu |
| Rounded Corners | 1.0.2 | https://github.com/klangman/CinnamonRoundedCorners (Spices) | `…/extensions/RoundedCorners@klangman` | Sudut jendela 12 px |
| Compiz Windows Effect | 2 | https://github.com/linuxmint/cinnamon-spices-extensions | `…/extensions/compiz-windows-effect@hermes83.github.com` | Wobbly windows |

Terpasang tapi **tidak aktif** (sudah ada dari tahap awal, boleh dihapus): CinnamonBurnMyWindows 1.2.1, transparent-panels 4.0.

## Applet

| Nama | Versi | Sumber | Isi |
|---|---|---|---|
| Control Center | 1.0 | buatan sendiri, `applets/control-center@liquid-glass` | Wi-Fi, Do Not Disturb, Night Light, Gaming Mode, Microphone, Appearance (light/dark), Screenshot, Display, Wallpaper, Settings, volume |

## Desklet

| Nama | Versi | Sumber | Isi |
|---|---|---|---|
| Glass Widgets | 1.0 | buatan sendiri, `desklets/glass-widgets@liquid-glass` | Jam, kalender, sistem, musik yang diputar (4 instance di kanan atas desktop) |

## Tema, ikon, kursor, font

| Komponen | Versi / commit | Sumber | Lisensi |
|---|---|---|---|
| MacTahoe GTK + window theme (Dark dan Light) | commit `1e45e19` (2026-09-28) | https://github.com/vinceliuice/MacTahoe-gtk-theme | MIT |
| LiquidGlass-Dark / LiquidGlass-Light (shell Cinnamon) | buatan sendiri | MacTahoe + `theme/liquidglass-overrides.css` (+ `-light.css`) | – |
| WhiteSur icon theme (WhiteSur, WhiteSur-dark) | commit `73d8040` (2026-09-10) | https://github.com/vinceliuice/WhiteSur-icon-theme | GPL-3.0 |
| WhiteSur cursors | commit `e190baf` (2025-04-05) | https://github.com/vinceliuice/WhiteSur-cursors | GPL-3.0 |
| Inter / Inter Display (jam lock screen) | 4.0 (`fonts-inter`, apt) | https://rsms.me/inter | OFL |
| Lock screen | buatan sendiri | `theme/lockscreen-gtk.css` → `~/.config/gtk-3.0/gtk.css` | – |

## Script

| Perintah | Lokasi | Fungsi |
|---|---|---|
| `glass-appearance light\|dark\|toggle\|status` | `~/.local/bin` (source: `scripts/glass-appearance`) | Ganti seluruh tampilan antara kaca terang dan gelap |
| `glass-profile gaming\|daily\|status` | `~/.local/bin` (source: `scripts/glass-profile`) | Matikan atau nyalakan efek berat untuk main game (dipanggil otomatis oleh GameMode) |
| `glass-preset classic\|ziuus\|status` | `~/.local/bin` (source: `scripts/glass-preset`) | Ganti gaya Liquid Glass (Blur Cinnamon) |
| `glass-widgets-editor` (app **Widgets**) | `~/.local/bin`, `~/.local/share/glass-widgets/` (source: `apps/glass-widgets-editor/`) | Atur widget desktop |
| `glass-standby` | `~/.local/bin` (source: `scripts/glass-standby`, `standby/standby.html`) | Jam StandBy layar penuh, 6 gaya (termasuk widget kaca) |
| `glass-idle` | `~/.local/bin`, autostart | 15 menit idle → StandBy, 60 menit → sleep |
| `phase6-verify.sh` | `scripts/` | Cek kesehatan setup, hanya membaca |

## Aplikasi

| App | Versi | Sumber | Lokasi |
|---|---|---|---|
| LocalSend | 1.19.0 | https://localsend.org | `~/.local/opt/localsend_app` |
| Nuclear | 1.56.4 | https://github.com/nukeop/nuclear | `~/.local/opt/nuclear` |
| OpenCode Desktop | 2.4.2 | https://opencode.ai | `~/.local/opt/opencode-desktop/OpenCode.AppImage` |
| OpenCode CLI | 2.4.2 | https://opencode.ai | `~/.opencode/bin/opencode` (1.18.4 lama dibackup) |
| Steam | `steam-installer` 1.0.0.79 (apt, **sudo**) | Ubuntu multiverse | `~/.steam/debian-installation` |
| Proton | Experimental (default untuk semua game) | Valve | library Steam |
| GameMode | 1.8.1 (apt, **sudo**) | Ubuntu | `~/.config/gamemode.ini` memanggil `glass-profile` |
| Vulkan 32-bit (`mesa-vulkan-drivers:i386`) | apt, **sudo** | Ubuntu | – |

Sudah dicoba lalu dilepas: SoulSync, Pear (installer-nya disimpan di `downloads/`).
Di luar project ini: launcher lama `Localsend_App` (LocalSend 1.18.2 di `~/Downloads`) adalah milikmu sendiri dan tidak diubah.

## Perubahan level sistem (sudo)

| File | Isi | Undo |
|---|---|---|
| `/etc/udev/rules.d/90-liquid-glass-ignore-dead-disk.rules` | Mengabaikan disk Seagate ST9500325AS yang rusak (terbaca 0 byte) supaya Suspend/Sleep tidak gagal | `sudo rm` file itu, lalu reboot |
| `/usr/lib/systemd/system-sleep/liquid-glass-gpu-fan` | Setelah bangun dari sleep, kontrol kipas otomatis RX 580 dipasang ulang (kalau tidak, kipas hampir full RPM) | `sudo rm` file itu |
| Layanan sistem dimatikan: cups-browsed, touchegg, ModemManager, kerneloops; cups jadi on-demand | Hemat RAM, tidak dipakai di PC ini | `scripts/stage26-ram-trim-rollback.sh` |

## Setting penting

| Setting | Nilai |
|---|---|
| Panel | `1:0:bottom` (dock, 50 px) dan `2:0:top` (top bar, 28 px); auto-hide bawaan Cinnamon **mati** (`['1:false', '2:false']`), dock yang mengatur sembunyi/muncul |
| Alt+Tab | `icons`, kaca |
| Shortcut | Super = menu, Super+Space = cari, Super+D = show desktop |
| Menu | 665×425, animasi nyala |
| Tombol jendela | `close,minimize,maximize:` (traffic light di kiri) |

## Tidak dikerjakan (dan alasannya)

| Item | Alasan |
|---|---|
| Tes RaceRoom | Update 75 GB tertahan karena PC masih pakai tethering HP. Lanjutkan setelah pakai Wi-Fi/LAN: buka Steam, biarkan update selesai, jalankan dengan Proton Experimental |
| Heroic Games Launcher | Hanya berguna kalau punya game Epic/GOG/Amazon. Tinggal bilang kalau perlu |
| MangoHud | Butuh `sudo apt install mangohud` (kamu yang ketik password). Opsional, untuk overlay FPS |
| Gamescope | Tidak perlu: monitor 60 Hz tunggal, game fullscreen sudah jalan tanpa compositor lewat Gaming Mode |
| Dynamic Island | Tidak dipasang: kontrol musik sudah ada di widget Now Playing dan applet suara. Widget desktop dibuat ringan sebagai desklet Cinnamon (Stage 27) |

## Backup dan rollback

- Setiap tahap punya folder di `backup/` (dari `stage0-20261126-175933` sampai `stage20-20261128-124419`). Tidak ada yang dihapus otomatis.
- Rollback per perubahan: kolom *Rollback* di [CHANGELOG.md](CHANGELOG.md).
- Kembali ke tampilan awal: perintah restore Stage 0 di akhir CHANGELOG. **Sudah dites 2026-11-28**: tema asli (WhiteSur-Dark, Mint-Y-Dark-Aqua, Mint-Y, Pebble-Slate, Yaru) dipasang, lalu tampilan Liquid Glass dikembalikan, dan semua nilai kembali persis (`reports/stage21-final.txt`, `screenshots/stage21-rollback-pair.png`).
- Seluruh sistem: snapshot Timeshift `2026-11-26_18-01-02` (sebelum semua perubahan) dan `2026-11-26_18-44-15` (sebelum Steam).
