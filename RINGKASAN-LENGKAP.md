# Liquid Glass Linux Mint: ringkasan lengkap

Semua yang dibuat, dipasang, dan diubah di PC ini dari 26 sampai 28 November 2026, dalam satu file. Detail teknis tiap perubahan (dengan cara rollback per baris) ada di [CHANGELOG.md](CHANGELOG.md). Daftar versi ada di [INVENTORY.md](INVENTORY.md), dan cara pakai sehari-hari di [README.md](README.md).

**Sistem:** Linux Mint 22.3, Cinnamon 6.6.9 (X11), Ryzen 5 2600, RX 580 8 GB, RAM 16 GB, monitor 1366×768 @ 59,86 Hz. Tidak ada reinstall. Desktop environment, kernel, dan driver tidak diganti.

---

## 1. Hasil akhirnya

- **Tampilan ala macOS Tahoe / iOS Liquid Glass**:
  - top bar berbentuk pil kaca melayang;
  - dock kaca melayang dengan magnification, ikon memantul, titik app yang terbuka, dan animasi naik dari bawah;
  - menu, notifikasi, OSD, tooltip, dan Alt+Tab memakai kaca yang sama.
- **Mode terang dan gelap**, ganti dengan satu tombol.
- **Lock screen kaca**, dengan transisi dari jam StandBy.
- **StandBy**: jam layar penuh dengan 6 gaya. Muncul sendiri setelah 15 menit tidak dipakai, lalu PC sleep sungguhan setelah 1 jam.
- **Widget desktop kaca**: jam, kalender, sistem, musik yang diputar. Posisinya diatur lewat app **Widgets**.
- **Control Center** buatan sendiri.
- **Gaming Mode** otomatis lewat GameMode, dan dock tidak muncul di atas game.
- **Sleep** yang benar-benar jalan, kipas GPU normal setelah bangun, dan RAM desktop saat idle sekitar 1,9 GB.

---

## 2. Yang saya buat sendiri (kode milik project ini)

| Nama | Lokasi terpasang | Source di project | Fungsi |
|---|---|---|---|
| **Mac Dock FX** (extension, v1.11) | `~/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass` | `extensions/mac-dock-fx@liquid-glass/` | Lihat rincian di bawah tabel |
| **Patch Centered Cinnamon Dock** | `~/.local/share/cinnamon/extensions/centered-cinnamon-dock@mostlynick3/6.4/extension.js` | `extensions/centered-cinnamon-dock-patched.js` | Lihat rincian di bawah tabel |
| **Control Center** (applet) | `~/.local/share/cinnamon/applets/control-center@liquid-glass` | `applets/control-center@liquid-glass/` | Wi‑Fi, Do Not Disturb, Night Light, Gaming Mode, Microphone, Appearance (terang/gelap), StandBy, Sleep, Screenshot, Display, Wallpaper, Settings, volume |
| **Glass Widgets** (desklet, v1.1) | `~/.local/share/cinnamon/desklets/glass-widgets@liquid-glass` | `desklets/glass-widgets@liquid-glass/` | Jam, Kalender, Sistem (CPU, RAM, suhu GPU/CPU, disk), Now Playing dengan tombol ⏮ ⏯ ⏭. Jalan di dalam Cinnamon (tidak ada proses tambahan). Klik kanan → Edit widgets… |
| **App Widgets** (`glass-widgets-editor`) | `~/.local/bin`, `~/.local/share/glass-widgets/`, ikon, menu, pin di dock | `apps/glass-widgets-editor/` | Atur widget di preview layar: geser, tambah, hapus, susun otomatis, Save |
| **StandBy** (`glass-standby`) | `~/.local/bin/glass-standby`, `~/.local/share/glass-standby/standby.html` | `scripts/glass-standby`, `standby/standby.html` | Lihat rincian di bawah tabel |
| **Windows Keys** (extension, v1.0) | `~/.local/share/cinnamon/extensions/windows-keys@liquid-glass` | `extensions/windows-keys@liquid-glass/` | Win+↓ pintar, Win+M / Win+Shift+M, Win+A, Win+I, Ctrl+Shift+Esc |
| **Glass Motion** (extension, v1.0) | `~/.local/share/cinnamon/extensions/glass-motion@liquid-glass` | `extensions/glass-motion@liquid-glass/` | Animasi buka, tutup, maximize, unmaximize, tile: kurva bezier, maximize tanpa isi yang tertarik, jam animasi mulai di frame pertama |
| **Patch Magic Lamp** | `~/.local/share/cinnamon/extensions/CinnamonMagicLamp@klangman/5.6/extension.js` | `extensions/magic-lamp-patched.js` | Genie 340 ms dengan kurva simetris (restore = kebalikan minimize), masuk ke tengah ikon dock, fade di ujung ikon; jiggle dimatikan sejak Stage 32 |
| **glass-idle** | `~/.local/bin/glass-idle` + autostart | `scripts/glass-idle` | Lihat rincian di bawah tabel |
| **glass-appearance** | `~/.local/bin` | `scripts/glass-appearance` | `light`/`dark`/`toggle`: ganti tema GTK, jendela, shell, ikon, dan warna kaca blur sekaligus |
| **glass-preset** | `~/.local/bin` | `scripts/glass-preset` | Ganti gaya Liquid Glass: `classic` (lama) atau `ziuus` (pembiasan di tepi plus pecahan warna, **aktif**) |
| **glass-profile** | `~/.local/bin` | `scripts/glass-profile` | `gaming` / `daily`: matikan dan nyalakan efek berat (dipanggil GameMode) |
| **Tema LiquidGlass-Dark / LiquidGlass-Light** | `~/.themes/` | `theme/liquidglass-overrides.css`, `theme/liquidglass-overrides-light.css` | MacTahoe ditambah gaya kaca seragam, widget, Control Center, Alt+Tab, placeholder drag tanpa biru |
| **Gaya lock screen** | `~/.config/gtk-3.0/gtk.css` | `theme/lockscreen-gtk.css` | Kolom password berbentuk pil kaca, avatar bulat, tombol kaca, bingkai kaca untuk cover musik/video |
| **Logo menu** (mata "Big Brother is watching you", Stage 29) | `~/.local/share/icons/hicolor/scalable/apps/liquid-glass-eye-symbolic.svg` | `theme/icons/` | Mengganti ikon grid 3×3, lalu tetes kaca. Tetes kaca (`liquid-glass-logo-symbolic`) tetap terpasang untuk rollback |
| **Hook kipas GPU** | `/usr/lib/systemd/system-sleep/liquid-glass-gpu-fan` (sudo) | `scripts/liquid-glass-gpu-fan.sleep-hook` | Memasang ulang kontrol kipas otomatis RX 580 setelah bangun dari sleep |
| **Aturan udev disk rusak** | `/etc/udev/rules.d/90-liquid-glass-ignore-dead-disk.rules` (sudo) | `scripts/fix-dead-disk-suspend.sh` | Mengabaikan Seagate ST9500325AS (terbaca 0 byte) yang membuat sleep gagal |

Rincian beberapa komponen:

- **Mac Dock FX**:
  - Dock: magnification ala macOS (ikon membesar ke atas, tetangga bergeser), ikon tajam saat membesar, ikon memantul saat app dibuka, titik di bawah app yang terbuka, label di atas ikon.
  - Top bar dan menu: baris strut di bawah pil top bar, menu muncul dari tombolnya, hover pada top bar terasa "hidup".
  - Notifikasi muncul dan keluar dengan animasi gaya macOS.
  - Resize menu yang mulus.
  - Tombol StandBy/Sleep di dialog power.
- **Patch Centered Cinnamon Dock**:
  - dock naik dari bawah dengan pantulan;
  - tidak muncul di atas game atau jendela fullscreen;
  - sudut 18/14 px dengan garis cahaya;
  - perbaikan ikon yang "nge-beat".
- **StandBy**:
  - Jam layar penuh dengan 6 gaya: Liquid Glass, Widgets (kalender, musik, CPU/RAM/GPU), Glass Dial, Analog, Bold, Aurora. Meredup otomatis di malam hari.
  - Transisi ke lock screen: jam meluncur ke posisi jam lock screen, dan kolom password muncul tanpa lompatan.
- **glass-idle**:
  - 15 menit idle → StandBy, 1 jam → sleep sungguhan.
  - Dilewati saat ada video, game, jendela fullscreen, Gaming Mode, atau download Steam.
  - Penahan sleep dari aplikasi Claude diabaikan.

---

## 3. Komponen pihak ketiga yang dipasang (semua sudah direview dulu)

| Komponen | Versi | Untuk apa |
|---|---|---|
| Blur Cinnamon (klangman) | 2.7.1 | Efek kaca blur dan Liquid Glass |
| Centered Cinnamon Dock (mostlynick3) | 1.2 + patch | Dock dan pil top bar melayang |
| Rounded Corners (klangman) | 1.0.2 | Sudut jendela 12 px dan bayangan |
| Compiz Windows Effect | 2 | Wobbly windows (sudah ada sebelumnya, tetap nyala) |
| Magic Lamp Effect (klangman) | 1.0.0 (commit 886a883) + patch | Efek minimize genie ala macOS |
| MacTahoe GTK theme (vinceliuice) | commit 1e45e19 | Tema app dan jendela, Dark dan Light |
| WhiteSur icons dan cursors (vinceliuice) | 73d8040 / e190baf | Ikon dan kursor ala macOS |
| Inter / Inter Display | 4.0 | Font jam lock screen dan widget |
| LocalSend | 1.19.0 | Kirim file seperti AirDrop |
| Nuclear | 1.56.4 | Musik (menggantikan SoulSync, lalu Pear) |
| OpenCode CLI dan Desktop | 2.4.2 | AI coding agent |
| Steam + Proton Experimental + Vulkan 32-bit | apt (sudo) | Game Windows |

Repo yang hanya dipelajari, tidak dijalankan:
- **ryohsuke1231/liquid-glass**: extension GNOME, tidak bisa jalan di Cinnamon. Dipakai sebagai acuan penyetelan kaca.
- **Sarthak-Cyb3r/macos-tahoe-linux-mint**: dicontoh gaya widget-nya. Install script-nya berisiko (`curl | sh`, LD_PRELOAD), jadi tidak dijalankan.
- **ziuus/liquid-glass**: engine Rust untuk Wayland. Resep shader-nya diterapkan sebagai preset `ziuus` di Blur.
- **OatsCG/Openmusic**: hanya untuk iOS/macOS, tidak bisa di Linux.

---

## 4. Urutan pengerjaan (semua stage)

| Stage | Kapan | Isi |
|---|---|---|
| 0 | 26 Nov | Backup lengkap pengaturan (dconf, extension, checksum) dan snapshot Timeshift |
| 1–2 | 26 Nov | Blur Cinnamon 2.7.1 dengan profil Liquid Glass |
| 3–4 | 26 Nov | Tema shell, top bar, dan dock melayang di tengah |
| 6 | 26 Nov | Sudut jendela membulat |
| 7 | 26 Nov | Gaming profile + GameMode. Sempat ada crash Cinnamon (Compiz + UPower); sudah diperbaiki dan dites ulang |
| Fase 5 | 26 Nov | Audit gaming, Steam terpasang, RaceRoom dipindah ke library Linux (drive Toshiba tetap read-only) |
| 8–8c | 26 Nov | Mac Dock FX: magnification, bounce, ikon tajam, dock pop-up, tidak muncul di atas game, perbaikan "beat" |
| 9 | 26 Nov | Control Center |
| 10–11 | 26 Nov | Tombol traffic-light di kiri, kursor WhiteSur, Super+Space untuk cari, ikon WhiteSur |
| Apps | 26–27 Nov | SoulSync → Pear → Nuclear, LocalSend, OpenCode 2 |
| 12–12d | 27 Nov | Tema MacTahoe, kaca disetel ke acuan liquid-glass, dock tanpa tile, titik app |
| 13 | 27 Nov | Satu gaya kaca yang seragam; top bar jadi pil melayang |
| 14 | 27 Nov | Lock screen kaca; notifikasi "Welcome" setiap habis main game diperbaiki |
| 15–18 | 27 Nov | Menu muncul dari tombolnya, animasi notifikasi, Super+D, menu terbuka lebih mulus, resize menu dari 4 ke ~50 fps, blur menu yang ternyata mati sejak Stage 13 diperbaiki |
| 19 | 28 Nov | Dock naik dari bawah. Auto-hide bawaan Cinnamon yang bentrok dimatikan lagi |
| 20 | 28 Nov | Mode terang/gelap, tombol Mic/Appearance/Wallpaper di Control Center, Alt+Tab kaca |
| 21 | 28 Nov | INVENTORY, tes rollback (tampilan asli dipasang lalu dikembalikan), cek akhir |
| 22–22e | 28 Nov | StandBy, sleep otomatis, transisi ke lock screen, transisi ke kolom password yang mulus, gaya Widgets dan Glass Dial |
| 23–23b | 28 Nov | Sleep gagal karena disk Seagate rusak (diabaikan lewat udev); penahan sleep dari Claude diabaikan |
| 24 | 28 Nov | StandBy dan Sleep di dialog power ("Suspend" diganti nama jadi "Sleep") |
| 25 | 28 Nov | Kipas GPU full RPM setelah sleep diperbaiki dengan hook systemd |
| 26 | 28 Nov | RAM: layanan yang tidak terpakai dimatikan; printer jadi menyala hanya saat dibutuhkan |
| 27 | 28 Nov | Widget desktop kaca |
| 28–28c | 28 Nov | Bingkai cover di lock screen, logo tetes kaca, widget gaya Tahoe, preset kaca `ziuus`, app Widgets, garis biru saat drag dihilangkan |
| — | 28 Nov | Autostart aplikasi Claude dimatikan (RAM idle tanpa aplikasi ~1,1 GB). Backup: `backup/claude-autostart-20261128/` |
| 29 | 28 Nov | Logo menu diganti mata "Big Brother is watching you" (1984) |
| 30–30c | 28 Nov | Efek minimize genie (Magic Lamp, klangman) dengan patch: gerak di-ease, 520 ms, masuk ke ikon dock, jiggle seperti jelly; dock naik sebentar saat minimize |
| 31 | 28 Nov | Shortcut ala Windows (Win+Shift+S, Win+L, Win+M, Win+Tab, dll.) lewat gsettings + extension Windows Keys |
| 32 | 28 Nov | Satu sistem gerak untuk buka, tutup, maximize, unmaximize, minimize, restore (extension Glass Motion + patch Magic Lamp). Jiggle dimatikan, maximize tanpa isi yang tertarik, genie dari ~33 ke ~50–60 fps |
| 33–37 | 28 Nov | Dock: setelah beberapa percobaan yang gagal (dock jadi selebar layar, tidak turun, getar), kode dock dikembalikan ke versi Stage 28 lalu permintaan dipasang satu per satu dengan uji otomatis: melayang 10 px, ikon di tengah, turun 5,5 detik setelah kursor pergi (saat ada jendela maximize), getar saat hover hilang. Tombol traffic light untuk aplikasi GTK4. Auto-hide "selalu" belum bisa (dock extension mematikan dirinya sendiri di mode itu) |

---

## 5. Shortcut dan perintah

| Tombol / perintah | Fungsi |
|---|---|
| Super | Menu aplikasi |
| Super+Space | Cari aplikasi (gaya Spotlight) |
| Super+D | Tampilkan desktop (sama dengan tombol di ujung kanan top bar) |
| Super+Alt+L | Looking Glass (debugger Cinnamon; dulu Super+L) |
| Win+Shift+S / PrtSc | Screenshot area ke clipboard |
| Win+PrtSc / Alt+PrtSc | Layar penuh ke file / jendela aktif ke clipboard |
| Win+L | Kunci layar |
| Win+S / Win+W | Cari / tampilkan widget |
| Win+R / Win+I / Win+A | Run / Settings / Control Center |
| Win+↑ / Win+↓ | Maximize / restore lalu minimize |
| Win+M / Win+Shift+M | Minimize semua / kembalikan |
| Win+Tab / Ctrl+Win+←→ | Semua jendela / pindah workspace |
| Ctrl+Shift+Esc | System Monitor (Task Manager) |
| Ctrl+Alt+Esc | Restart Cinnamon kalau tampilan macet (bukan shortcut harian) |
| `glass-appearance toggle` | Ganti mode terang/gelap |
| `glass-preset ziuus` / `glass-preset classic` | Ganti gaya kaca |
| `glass-standby` | Buka jam StandBy |
| `glass-widgets-editor` | Buka app Widgets |
| `glass-profile gaming` / `daily` / `status` | Gaming Mode manual |
| `bash ~/liquid-glass-project/scripts/phase6-verify.sh` | Cek kesehatan seluruh setup (hanya membaca) |

Pengaturan StandBy dan sleep ada di `~/.config/glass-standby/config.json`:
- `standby_min`: menit idle sebelum StandBy muncul;
- `sleep_min`: menit idle sebelum PC sleep;
- `ignore_inhibitors`: app yang penahan sleep-nya diabaikan;
- `face`: gaya jam StandBy.

---

## 6. Perubahan level sistem (pakai sudo, password diketik kamu sendiri)

| Perubahan | Undo |
|---|---|
| Steam (`steam-installer`) + paket 32-bit, GameMode | `sudo apt remove steam-installer`, atau restore Timeshift |
| Aturan udev untuk mengabaikan disk Seagate rusak | `sudo rm /etc/udev/rules.d/90-liquid-glass-ignore-dead-disk.rules` lalu reboot |
| Hook kipas GPU setelah sleep | `sudo rm /usr/lib/systemd/system-sleep/liquid-glass-gpu-fan` |
| Layanan dimatikan: cups-browsed, touchegg, ModemManager, kerneloops. cups jadi on-demand (socket dan path aktif) | `bash scripts/stage26-ram-trim-rollback.sh` |

Semua perubahan lain ada di level user, tanpa sudo.

---

## 7. Backup dan rollback

- Folder `backup/` berisi backup sebelum setiap tahap, dari `stage0-20261126-175933` sampai `stage28b-*`. Tidak ada yang dihapus otomatis.
- Snapshot Timeshift: `2026-11-26_18-01-02` (sebelum semua perubahan) dan `2026-11-26_18-44-15` (sebelum Steam).
- Kembali ke tampilan awal: perintah restore Stage 0 di akhir CHANGELOG. Sudah dites dan berhasil (Stage 21).
- Rollback per bagian: kolom *Rollback* di setiap tabel CHANGELOG.

---

## 8. Masalah yang ditemukan dan diperbaiki

| Masalah | Penyebab | Perbaikan |
|---|---|---|
| Cinnamon crash saat tes Gaming Mode | Compiz windows effect + UPower saat dimatikan tanpa restart | Gaming Mode tidak lagi menyentuh Compiz |
| Notifikasi "Welcome" setiap habis main game | Extension menganggap dirinya baru dipasang | `glass-profile daily` membersihkan flag `new-install` |
| Ikon dock "nge-beat" | Dock membangun ulang semua ikon 2× per detik | Patch dock |
| Menu tidak ter-blur sama sekali (sejak Stage 13) | Blur tipe 10 tidak bekerja di menu | Diganti tipe 8 |
| Resize menu cuma 4 fps | Shadow CSS dihitung CPU setiap ukuran berubah | Shadow dihapus, blur dijeda saat resize: ~50 fps |
| Dock cuma fade, tidak naik | Auto-hide bawaan Cinnamon nyala lagi dan bentrok | Dimatikan; dock yang mengatur sendiri |
| Suspend tidak jalan | Disk Seagate 500 GB rusak (0 byte) menolak tidur | Diabaikan lewat aturan udev |
| Kipas GPU full setelah sleep | Bug amdgpu Polaris: kurva kipas tidak dipasang ulang | Hook systemd setelah bangun |
| Thumbnail video di lock screen aneh | Gaya avatar bulat ikut kena ke gambar media | Gaya dipisah; cover dapat bingkai kaca |
| Printer tidak akan jalan setelah reboot | Mematikan cups.service ikut mematikan socket-nya | Socket dan path diaktifkan lagi |

**Insiden dari saya sendiri** (sudah dicatat di CHANGELOG):
- Satu klik tes mengenai tombol "Show the desktop" (Stage 14). Sudah dikembalikan.
- Tes klik app Widgets mengenai **sidebar aplikasi Claude** dan memindah tampilannya ke chat lain (Stage 28). Tidak ada yang terketik atau terkirim. Tes klik di layar untuk app itu sekarang selalu mengecek jendela aktif dulu, dan tidak dipakai lagi.

---

## 9. Belum dikerjakan atau sengaja tidak dipasang

| Item | Status |
|---|---|
| Tes RaceRoom | Update 75 GB belum selesai. Biarkan Steam mengunduh lewat Wi‑Fi, lalu main dengan Proton Experimental |
| Bingkai cover di lock screen | Belum saya lihat langsung (butuh layar terkunci saat video diputar) |
| Heroic, MangoHud, Gamescope | Opsional; tidak dipasang |
| Widget cuaca | Belum ada; butuh lokasi dan koneksi ke layanan cuaca, jadi menunggu izinmu |
| Login screen (LightDM) | Belum diubah (butuh sudo) |
| Dynamic Island | Tidak dibuat; kontrol musik sudah ada di widget dan applet suara |

---

## 10. Peta folder project (`~/liquid-glass-project`)

| Folder / file | Isi |
|---|---|
| `RINGKASAN-LENGKAP.md` | File ini |
| `README.md` | Cara pakai, shortcut, masalah umum |
| `CHANGELOG.md` | Setiap perubahan dengan cara rollback-nya |
| `INVENTORY.md` | Versi, sumber, lokasi, perubahan sistem |
| `PHASE2_DESIGN.md` | Desain dan alasan memilih komponen di awal |
| `extensions/`, `applets/`, `desklets/`, `apps/`, `standby/`, `theme/` | Source code buatan sendiri |
| `scripts/` | Semua script stage, installer, tes, dan diagnosa |
| `backup/` | Backup sebelum setiap tahap |
| `downloads/` | File unduhan yang sudah direview (dengan checksum) |
| `reports/` | Hasil cek dan diagnosa |
| `screenshots/` | Screenshot hasil tes |
