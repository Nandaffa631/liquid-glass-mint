# Phase 2 — Technical Design: Liquid Glass on Linux Mint Cinnamon

Prepared 2026-11-26 from the Phase 1 audit. Nothing has been installed or changed yet.

---

## 1. Confirmed system

| Item | Value | Design consequence |
|---|---|---|
| OS | Linux Mint 22.3 Zena (Ubuntu 24.04 base) | Every candidate supports it |
| Desktop | Cinnamon 6.6.9, **X11** | X11 is the fully supported path for Blur Cinnamon (Wayland support is experimental) |
| Kernel | 7.0.0-43-generic | Don't touch it |
| CPU / RAM | Ryzen 5 2600 (6c/12t), 16 GB | Plenty of headroom |
| GPU | RX 580 8 GB, `amdgpu` + Mesa 25.2.8 (radeonsi / RADV, Vulkan 1.4) | Good open driver, ready for Proton. **No driver changes needed** |
| Display | **1366×768 @ 59.86 Hz** over DisplayPort | **120 Hz is impossible on this monitor** (EDID max is 75 Hz, and only at ≤1024×768). Target is 60 Hz. The small screen calls for compact panel/dock sizes |
| System disk | NVMe, ext4 on LVM, 752 GB free | Room for a Linux game library |
| Game disk | Toshiba 1 TB, `sdc3` "Main place for games and data" (NTFS, 453 GB, not mounted) | Read only. Copy games over, never run them from NTFS (see §7) |
| Hardware | No battery, no backlight, no Bluetooth adapter | The Control Center leaves out brightness, battery and Bluetooth instead of faking them |
| Timeshift | rsync, daily, 5 snapshots, latest today | On the **same NVMe**, so it doesn't protect against that disk failing, and it doesn't include home by default |

What you already have: WhiteSur-Dark GTK theme (user-level, Aug 2026, includes a `cinnamon/` shell theme), Pebble-Slate icons, Inter Display font, **Blur Cinnamon 2.6.0** (enabled), Compiz windows effect (enabled), Burn My Windows and Transparent Panels (installed, disabled).

---

## 2. Decision: native Cinnamon route, **not** MacShell

### What reviewing MacShell turned up (repo cloned and read, commit `4f53f6d`, 2026-11-14)

| Finding | Why it matters |
|---|---|
| A single developer, published 12 days ago, **0 stars, 0 forks, 0 issues** | Nobody else has tested it. The README itself says "a clean-machine install has not been performed" |
| Tested only on NVIDIA. The README says the **Mesa (AMD/Intel) path is untested** | That's your exact GPU path |
| **There's no GPU check in the installer.** It checks only distro, Cinnamon and X11 | It would install on your RX 580 *without* `--force`, so there's no safety gate to rely on |
| It downloads its own **Mesa 26.3 + Quickshell through nix-portable/proot** (~1.5 GB download, ~3 GB on disk) and runs the shell on that Mesa, not your system Mesa 25.2.8 | Running a second Mesa stack on AMD under proot is exactly the untested part. On NVIDIA it borrows the host driver instead |
| Its glass "refracts the wallpaper, not live windows" (README) | Blur Cinnamon's *dynamic* mode blurs a live desktop clone, which is visually more genuine |
| Its default install hides the Cinnamon panel, takes over `org.freedesktop.Notifications`, registers its own `org.cinnamon.ScreenSaver` D-Bus service, overwrites `~/.config/gtk-3.0/gtk.css` and `gtk-4.0/gtk.css`, makes its "Finder" the default folder handler, and changes the wallpaper, fonts, button layout and Super key | A large surface area. The uninstaller restores from a first-run backup, which is decent, but it's a lot to undo if it misbehaves |
| Lock screen: the password stays in stock `cinnamon-screensaver`/PAM, and the glass is a visual layer | Better than feared. Still, the README calls it "not a separately audited security component" |
| License MIT (themes GPL-3.0) | Fine |

**Verdict:** this is the case your brief anticipated. Untested on Mesa, new, and invasive. **Don't install it now.** We can revisit in a few months if other people report AMD success. If you ever want to try it, the safe way is `install.sh --dry-run`, then `--no-settings --keep-panel --no-start`, after a Timeshift snapshot.

### Chosen stack (the smallest set that works)

| Component | Source | Version | Role | sudo? |
|---|---|---|---|---|
| **Blur Cinnamon** | Cinnamon Spices (official) | 2.6.0 → **2.7.1** | All the glass: panels, menus, notifications, OSD, tooltips, Alt-Tab, optional windows. 2.7.0 added the **Liquid Glass** shader (refraction, bezel, rim, Fresnel glare, inner shadow, chromatic dispersion) and a fix for a GPU memory leak on Cinnamon 6.2+. 2.7.1 can **make windows opaque when maximized or fullscreen** | No |
| **Centered Cinnamon Dock** | Cinnamon Spices | 1.2 | Turns the bottom panel into a floating, centered, auto-hiding dock. Blur Cinnamon 2.7 has explicit support for it | No |
| **WhiteSur-Dark** (GTK + Cinnamon shell theme) | Already in `~/.themes` | installed | Consistent GTK apps. Its Cinnamon theme replaces Mint-Y-Dark-Aqua for a matching shell | No |
| **Rounded Corners** *(optional, stage 6)* | Cinnamon Spices | 1.0.2 | Rounded window corners. Blur Cinnamon matches its radius automatically | No |
| **GameMode** | Already installed (1.8.1) | installed | Switches to the gaming profile automatically (§6) | No |

**Removed from the stack:** Compiz windows effect (wobbly windows). It doesn't look like iOS, its metadata targets Cinnamon 5.2, and it costs GPU time on every window move. Transparent Panels stays disabled (Blur Cinnamon's docs say it conflicts). Burn My Windows stays disabled (it's optional later, and Blur 2.7 supports it).

**Alternatives considered:** Mint-Dock (lists Cinnamon 6.6 support but has no Blur integration, so it's the fallback dock). Blur Cinnamon's own panel *Custom CSS* (margins + border-radius) can make a centered rounded panel with no dock extension at all, which is fallback #2.

All desktop work is **user-level**, in `~/.local/share/cinnamon/extensions` and `~/.config/cinnamon/spices`. **No sudo, no apt packages, no repos.** Total download is under 5 MB.

---

## 3. What will be real, partial, or visual only

| Feature | Status | How / why |
|---|---|---|
| Glass top bar, dock, menus, notifications, tooltips, OSD, Alt-Tab | ✅ **Real** | Blur Cinnamon, dynamic mode, blurs what is actually behind |
| Liquid Glass refraction, rim light, glare, dispersion | ✅ Real shader / 🎨 visual | A genuine GPU effect. The "refraction" is an optical approximation, not physics |
| Light + dark appearance | ✅ | WhiteSur Light/Dark variants + a toggle (Control Center) |
| Dock: pinned apps, running indicators, window previews, grouping | ✅ | Cinnamon's grouped-window-list applet (thumbnails on hover) |
| Dock auto-hide, correct with maximized/fullscreen windows | ✅ | Centered Dock auto-hide, Cinnamon panel visibility rules |
| Dock **magnification** | ✅ Available (corrected in Stage 4) | Centered Cinnamon Dock 1.2 has hover zoom (set to 1.25×). My earlier note that it was unavailable was wrong |
| Control Center: volume, output device, mic, media (MPRIS), network, notifications/DND, Night Light, dark/light | 🟡 Real controls, partly grouped | Cinnamon's own applets are real. A unified iOS-style grid doesn't exist on Spices, so I can **write a small custom applet** in Phase 4 that uses only real gsettings/Cinnamon APIs, with clearly labelled shortcuts where a direct toggle isn't safe |
| Brightness, battery, Bluetooth | ⛔ Omitted | No backlight (desktop monitor), no battery, no BT adapter detected. Monitor brightness over DDC/CI would need `i2c` group changes (sudo), so it's skipped |
| Rounded window corners | 🟡 Partial | Rounded Corners extension. GTK4/libadwaita apps are already rounded; some apps and fullscreen windows are excluded by design |
| Window open/close/minimize animations | ✅ | Cinnamon's built-in effects, tuned (scale/fade, speed) |
| Notifications | ✅ | Cinnamon's own daemon + glass. **No second daemon** |
| Spotlight-like search | 🟡 | The Cinnamon menu (Super) searches apps and settings. A file-level launcher is optional later and would add a background process |
| Lock screen | 🟡 Visual only (wallpaper) | **Stock `cinnamon-screensaver` + PAM stays.** No replacement |
| Widgets (clock, calendar, weather) | 🟡 | Cinnamon desklets from Spices. Optional, Phase 4 |
| Dynamic Island | ❌ | No maintained, trustworthy implementation. Skipped |
| GTK4 / libadwaita apps themed | 🟡 | Only if WhiteSur's GTK4 files are linked into `~/.config/gtk-4.0` (user-level, optional, can break on libadwaita updates) |
| 120 Hz | ❌ | Your monitor can't do it. 60 Hz native is correct |

---

## 4. Layout for a 1366×768 screen

- **Top bar** (~28 px, glass): menu (left), window title area, clock (centre), tray / network / sound / notifications / Control Center (right).
- **Bottom dock** (~48 px icons, floating, centered, auto-hide "intelligent" mode): pinned + running apps.
- Your current single 45 px bottom panel is **kept in the backup** and can be restored in one command.

---

## 5. Performance expectations

- Dual Kawase / Liquid Glass at 1366×768 over a ~28 px bar and a small dock is light work for an RX 580. Expect a few % GPU at idle.
- The costliest options are blurring **application windows** and **large dynamic areas**, so they stay **off** by default.
- Measured with no new tools: `/sys/class/drm/card1/device/gpu_busy_percent`, plus Mission Center (already installed). I'll take an idle baseline before stage 1 and check after each stage.

---

## 6. Two profiles

| | Daily / Desktop | Gaming / Performance |
|---|---|---|
| Blur Cinnamon | Liquid Glass, balanced | **Extension disabled** (glass gone, plain theme panel) |
| Window animations | On | Off |
| `org.cinnamon.muffin unredirect-fullscreen-windows` | false (current) | **true**, so fullscreen games bypass the compositor (lower latency, no effects drawn) |
| Switch | `glass-profile daily` | `glass-profile gaming`, run **automatically** by GameMode's `start`/`end` hooks (`~/.config/gamemode.ini`) when a game launches with `gamemoderun %command%` |

This is one small user-level script in `~/.local/bin`, which you'll read before it's used.

---

## 7. Games on the NTFS drive (Phase 5 preview)

- **First, a read-only mount** of `sdc3` (`udisksctl mount -b /dev/sdc3 -o ro`, no sudo) to inventory which stores' folders exist (`steamapps`, `Epic Games`, `GOG Galaxy`…). Read-only also protects it if Windows Fast Startup/hibernation left it "dirty".
- **Don't run games from NTFS.** Valve's own guidance is that Proton on NTFS breaks (permissions, case/colon filenames, prefix symlinks). The plan is a **new Linux Steam library on the NVMe** (752 GB free > the 453 GB partition). Copy `steamapps/common/<Game>` + its `appmanifest_*.acf`, and Steam then *verifies* instead of re-downloading. The originals stay untouched.
- **Steam:** Mint's Software Manager system package (sudo + i386 multiarch, confirmed at Phase 5). **Heroic:** Flathub `--user` for Epic/GOG/Amazon if needed.
- **One test title first**, checked against ProtonDB, before anything else.

---

## 8. Staged plan with rollback

Every stage ends with a check (Cinnamon still running, no errors in `~/.xsession-errors`, GPU idle %) before the next one starts. Every change gets logged in `~/liquid-glass-project/CHANGELOG.md`.

| Stage | Action | sudo | Rollback |
|---|---|---|---|
| **0. Backup** | (a) Timeshift on-demand snapshot "pre-liquid-glass". (b) `dconf dump /` → `backup/dconf-full.ini`. (c) Copy `~/.config/cinnamon/spices/`, `~/.local/share/cinnamon/`, `~/.config/gtk-3.0/` to `backup/`. (d) **You**: copy irreplaceable personal files to the Toshiba or USB drive | (a) only, **you type the password** | n/a |
| **1. Clean effects** | Disable Compiz windows effect (files kept) | No | Re-add it to `enabled-extensions` |
| **2. Update Blur Cinnamon** | 2.6.0 → 2.7.1 through the Cinnamon Extensions manager. Configure Liquid Glass + dynamic blur on panel/menus/notifications/OSD/tooltips/Alt-Tab; windows off; "opaque when maximized/fullscreen" on | No | Restore `BlurCinnamon@klangman.json` from backup, or disable the extension |
| **3. Shell theme** | Cinnamon theme Mint-Y-Dark-Aqua → WhiteSur-Dark (already installed). Check contrast on bright and dark wallpapers | No | `gsettings set org.cinnamon.theme name 'Mint-Y-Dark-Aqua'` |
| **4. Layout** | Add the top bar, move applets, install Centered Cinnamon Dock on the bottom panel | No | `dconf load /org/cinnamon/ < backup/...` + disable the dock |
| **5. Animations** | Tune Cinnamon effects (scale/fade, speed) | No | Restore 4 gsettings keys |
| **6. Rounded Corners** *(optional)* | Install from Spices, test with Firefox, Nemo, terminal, a GTK4 app, and fullscreen | No | Disable/remove the extension |
| **7. Profiles** | `glass-profile` script + GameMode hooks | No | Delete the script, remove the gamemode.ini lines |
| Phase 4 | Glass tuning, Control Center applet, desklets, optional icons (WhiteSur icons, user-level) | No | Per item |
| Phase 5 | Steam (sudo), game copy, ProtonDB check, one test game | Steam only | apt remove; originals untouched |

**Emergency recovery if Cinnamon misbehaves:** Ctrl+Alt+Esc restarts Cinnamon. If it's still broken, go to a TTY (Ctrl+Alt+F2), log in, run `gsettings set org.cinnamon enabled-extensions "[]"` and `dconf load / < ~/liquid-glass-project/backup/dconf-full.ini`, then return with Ctrl+Alt+F7. Timeshift is the last resort for system files (there won't be any system-file changes before Phase 5).
