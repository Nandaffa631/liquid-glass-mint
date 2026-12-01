# Liquid Glass Linux Mint: full summary

Everything that was built, installed and changed on this PC from 26 to 28 November 2026, in one file. The technical detail of each change (with a rollback per row) is in [CHANGELOG.md](CHANGELOG.md), versions are in [INVENTORY.md](INVENTORY.md), and everyday use is in [README.md](README.md).

**System:** Linux Mint 22.3, Cinnamon 6.6.9 (X11), Ryzen 5 2600, RX 580 8 GB, 16 GB RAM, 1366×768 @ 59.86 Hz monitor. No reinstall; the desktop environment, kernel and drivers were not replaced.

---

## 1. The result

- **A macOS Tahoe / iOS Liquid Glass look:**
  - the top bar is a floating glass pill;
  - a floating glass dock with magnification, launch bounce, dots under open apps, and a rise-from-below animation;
  - menus, notifications, OSD, tooltips and Alt+Tab use the same glass.
- **macOS-style window motion:** genie minimize into the app's dock icon, and smooth open, close and maximize (maximize reveals the window instead of stretching it).
- **Light and dark mode**, one button.
- **Glass lock screen**, with a transition from the StandBy clock.
- **StandBy:** a full-screen clock with 6 faces. Appears after 15 idle minutes; the PC really sleeps after 1 hour.
- **Glass desktop widgets:** clock, calendar, system, now playing, LocalSend (drop files to send). Arranged in the **Widgets** app.
- **Windows-style shortcuts** for hands used to Windows (Win+Shift+S, Win+L, Win+M, Win+Tab, Ctrl+Shift+Esc…).
- A **Control Center** written for this setup.
- **Automatic Gaming Mode** through GameMode; the dock never shows over a game.
- **Sleep that works**, a normal GPU fan after waking, and an idle desktop of about 1.1 GB RAM.

---

## 2. Written for this project

| Name | Installed at | Source here | Purpose |
|---|---|---|---|
| **Mac Dock FX** (extension, v1.12) | `~/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass` | `extensions/mac-dock-fx@liquid-glass/` | See below |
| **Centered Cinnamon Dock patch** | `~/.local/share/cinnamon/extensions/centered-cinnamon-dock@mostlynick3/6.4/extension.js` | `extensions/centered-cinnamon-dock-patched.js` | See below |
| **Magic Lamp patch** | `~/.local/share/cinnamon/extensions/CinnamonMagicLamp@klangman/5.6/extension.js` | `extensions/magic-lamp-patched.js` | 340 ms genie with symmetric easing (restore = minimize reversed), aims at the middle of the dock icon, fades at the icon end |
| **Glass Motion** (extension, v1.0) | `~/.local/share/cinnamon/extensions/glass-motion@liquid-glass` | `extensions/glass-motion@liquid-glass/` | Open, close, maximize, unmaximize, tile: cubic-bezier curves, maximize without stretched contents, the animation clock starts at the first drawn frame |
| **Big Brother Eye** (extension, v1.0) | `~/.local/share/cinnamon/extensions/big-brother-eye@liquid-glass` | `extensions/big-brother-eye@liquid-glass/` | The menu eye comes alive: follows the pointer, blinks, sweeps like a surveillance camera when idle, dilates when the pointer is near, narrows on hover; tooltip BIG BROTHER IS WATCHING YOU |
| **Windows Keys** (extension, v1.0) | `~/.local/share/cinnamon/extensions/windows-keys@liquid-glass` | `extensions/windows-keys@liquid-glass/` | Smart Win+↓, Win+M / Win+Shift+M, Win+A, Win+I, Ctrl+Shift+Esc |
| **LocalSend drop helper** (`glass-localsend-drop`) | `~/.local/bin/glass-localsend-drop` + autostart | `scripts/glass-localsend-drop` | Makes the LocalSend widget a drop target: during any drag it puts a drop target exactly over the card, above all windows; dropped files open in LocalSend's Send page (also when it is already open). `--choose` = file picker (clicking the card) |
| **Control Center** (applet) | `~/.local/share/cinnamon/applets/control-center@liquid-glass` | `applets/control-center@liquid-glass/` | Wi‑Fi, Do Not Disturb, Night Light, Gaming Mode, Microphone, Appearance (light/dark), StandBy, Sleep, Screenshot, Display, Wallpaper, Settings, volume |
| **Glass Widgets** (desklet, v1.1) | `~/.local/share/cinnamon/desklets/glass-widgets@liquid-glass` | `desklets/glass-widgets@liquid-glass/` | Clock, Calendar, System (CPU, RAM, GPU/CPU temperature, disk), Now Playing with ⏮ ⏯ ⏭, LocalSend (drop files or click to send). Runs inside Cinnamon (no extra process). Right-click → Edit widgets… |
| **Widgets app** (`glass-widgets-editor`) | `~/.local/bin`, `~/.local/share/glass-widgets/`, icon, menu entry, pinned on the dock | `apps/glass-widgets-editor/` | Arrange the widgets on a screen preview: drag, add, remove, auto-arrange, Save |
| **StandBy** (`glass-standby`) | `~/.local/bin/glass-standby`, `~/.local/share/glass-standby/standby.html` | `scripts/glass-standby`, `standby/standby.html` | See below |
| **glass-idle** | `~/.local/bin/glass-idle` + autostart | `scripts/glass-idle` | See below |
| **glass-appearance** | `~/.local/bin` | `scripts/glass-appearance` | `light`/`dark`/`toggle`: GTK (GTK3 and GTK4), window, shell and icon themes and the glass tint together |
| **glass-preset** | `~/.local/bin` | `scripts/glass-preset` | Liquid Glass style: `classic` (earlier) or `ziuus` (edge refraction plus colour fringing, **active**) |
| **glass-profile** | `~/.local/bin` | `scripts/glass-profile` | `gaming` / `daily`: heavy effects off and on (called by GameMode) |
| **LiquidGlass-Dark / LiquidGlass-Light themes** | `~/.themes/` | `theme/liquidglass-overrides.css`, `theme/liquidglass-overrides-light.css` | MacTahoe plus one glass style, widgets, Control Center, Alt+Tab, a drag placeholder without the blue outline, dock icons centred in the pill |
| **Lock-screen style** | `~/.config/gtk-3.0/gtk.css` | `theme/lockscreen-gtk.css` | Glass pill password field, round avatar, glass buttons, glass frame around music/video covers |
| **Menu logo** (an eye, "Big Brother is watching you") | `~/.local/share/icons/hicolor/scalable/apps/liquid-glass-eye-symbolic.svg` | `theme/icons/` | Replaces the 3×3 grid (and the earlier glass drop, still installed for rollback) |
| **GPU fan hook** | `/usr/lib/systemd/system-sleep/liquid-glass-gpu-fan` (sudo) | `scripts/liquid-glass-gpu-fan.sleep-hook` | Re-installs the RX 580's automatic fan control after sleep |
| **Dead-disk udev rule** | `/etc/udev/rules.d/90-liquid-glass-ignore-dead-disk.rules` (sudo) | `scripts/fix-dead-disk-suspend.sh` | Ignores a Seagate ST9500325AS (reads as 0 bytes) that made sleep fail |

Details:

- **Mac Dock FX**
  - Dock: macOS magnification (icons grow upward, neighbours spread; paused while the dock moves), sharp icons when magnified, launch bounce, dots under open apps, labels above icons.
  - Top bar and menus: a strut row under the top-bar pill, menus grow out of their button, a lively hover on the top bar.
  - Notifications come in and leave with a macOS-style animation.
  - Smooth menu resizing.
  - StandBy/Sleep buttons in the power dialog.
- **Centered Cinnamon Dock patch**
  - the dock rises from below with a small spring;
  - never shows over games or fullscreen windows;
  - 18/14 px corners with a light rim;
  - fix for icons that "beat".
- **StandBy**
  - Full-screen clock with 6 faces: Liquid Glass, Widgets (calendar, music, CPU/RAM/GPU), Glass Dial, Analog, Bold, Aurora. Dims itself at night.
  - Transition to the lock screen: the clock glides to the lock-screen clock's position and the password field appears without a jump.
- **glass-idle**
  - 15 idle minutes → StandBy, 1 hour → real sleep.
  - Skipped while a video plays, a game runs, a window is fullscreen, Gaming Mode is on, or Steam is downloading.
  - Sleep inhibitors from the Claude desktop app are ignored.

---

## 3. Third-party components installed (all reviewed first)

| Component | Version | Used for |
|---|---|---|
| Blur Cinnamon (klangman) | 2.7.1 | Glass blur and Liquid Glass |
| Centered Cinnamon Dock (mostlynick3) | 1.2 + patch | The floating dock and top-bar pill |
| Rounded Corners (klangman) | 1.0.2 | 12 px window corners and shadow |
| Compiz Windows Effect | 2 | Wobbly windows (already there, kept on) |
| Magic Lamp Effect (klangman) | 1.0.0 (commit 886a883) + patch | macOS genie minimize |
| MacTahoe GTK theme (vinceliuice) | commit 1e45e19 | App and window themes, Dark and Light (GTK3 and GTK4) |
| WhiteSur icons and cursors (vinceliuice) | 73d8040 / e190baf | macOS-style icons and cursor |
| Inter / Inter Display | 4.0 | Lock-screen and widget clock font |
| LocalSend | 1.19.0 | AirDrop-style file sending |
| Nuclear | 1.56.4 | Music (replaced SoulSync, then Pear) |
| OpenCode CLI and Desktop | 2.4.2 | AI coding agent |
| Steam + Proton Experimental + 32-bit Vulkan | apt (sudo) | Windows games |

Studied only, never run:
- **ryohsuke1231/liquid-glass:** a GNOME extension that cannot run on Cinnamon; used as a reference for tuning the glass.
- **Sarthak-Cyb3r/macos-tahoe-linux-mint:** its widget style was borrowed. Its install script is risky (`curl | sh`, LD_PRELOAD), so it was not run.
- **ziuus/liquid-glass:** a Rust engine for Wayland. Its shader recipe became the `ziuus` preset in Blur Cinnamon.
- **klangman/CinnamonBurnMyWindows:** reviewed as a replacement for Magic Lamp; its genie is the same algorithm, it has no maximize animation, and window shadows pop. Not installed.
- **OatsCG/Openmusic:** iOS/macOS only.

---

## 4. All stages

| Stage | When | What |
|---|---|---|
| 0 | 26 Nov | Full settings backup (dconf, extensions, checksums) and a Timeshift snapshot |
| 1–2 | 26 Nov | Blur Cinnamon 2.7.1 with a Liquid Glass profile |
| 3–4 | 26 Nov | Shell theme, top bar, centred floating dock |
| 6 | 26 Nov | Rounded window corners |
| 7 | 26 Nov | Gaming profile + GameMode. A Cinnamon crash (Compiz + UPower) was fixed and retested |
| Phase 5 | 26 Nov | Gaming audit, Steam installed, RaceRoom moved to a Linux library (the Toshiba drive stayed read-only) |
| 8–8c | 26 Nov | Mac Dock FX: magnification, bounce, sharp icons, dock pop-up, never over games, "beat" fix |
| 9 | 26 Nov | Control Center |
| 10–11 | 26 Nov | Traffic-light buttons on the left, WhiteSur cursor, Super+Space search, WhiteSur icons |
| Apps | 26–27 Nov | SoulSync → Pear → Nuclear, LocalSend, OpenCode 2 |
| 12–12d | 27 Nov | MacTahoe theme, glass tuned to the liquid-glass reference, dock without tiles, app dots |
| 13 | 27 Nov | One glass style everywhere; the top bar becomes a floating pill |
| 14 | 27 Nov | Glass lock screen; a "Welcome" notification after every game fixed |
| 15–18 | 27 Nov | Menus grow from their button, notification animation, Super+D, smoother menu opening, menu resize from 4 to ~50 fps, menu blur (off since Stage 13) fixed |
| 19 | 28 Nov | The dock rises from below. Cinnamon's conflicting panel auto-hide switched off again |
| 20 | 28 Nov | Light/dark mode, Mic/Appearance/Wallpaper in Control Center, glass Alt+Tab |
| 21 | 28 Nov | INVENTORY, rollback test (original look applied, then restored), final check |
| 22–22e | 28 Nov | StandBy, automatic sleep, transition to the lock screen and a jump-free password field, Widgets and Glass Dial faces |
| 23–23b | 28 Nov | Sleep failed because of a dead Seagate disk (ignored with udev); the Claude app's sleep inhibitor ignored |
| 24 | 28 Nov | StandBy and Sleep in the power dialog ("Suspend" renamed "Sleep") |
| 25 | 28 Nov | GPU fan at full speed after sleep fixed with a systemd hook |
| 26 | 28 Nov | RAM: unused services off; printing starts on demand |
| 27 | 28 Nov | Glass desktop widgets |
| 28–28c | 28 Nov | Lock-screen cover frame, glass-drop logo, Tahoe-style widgets, `ziuus` glass preset, Widgets app, blue drag outline removed |
| — | 28 Nov | Claude desktop app autostart off (idle RAM without apps ~1.1 GB) |
| 29 | 28 Nov | Menu logo replaced by an eye ("Big Brother is watching you", 1984) |
| 30–30c | 28 Nov | Genie minimize (Magic Lamp) with a patch: eased motion, into the dock icon |
| 31 | 28 Nov | Windows-style shortcuts via gsettings + the Windows Keys extension |
| 32 | 28 Nov | One motion system for open, close, maximize, unmaximize, minimize, restore (Glass Motion + Magic Lamp patch): no jiggle, maximize without stretched contents, genie from ~33 to ~50–60 fps |
| 32b–35 | 28 Nov | Dock tweaks that went wrong (full-width bars, a dock that never hid, two Cinnamon freezes), all recorded in the CHANGELOG |
| 40 | 1 Dec | LocalSend becomes a Glass Widgets card (same glass, in the Widgets app); the helper only catches drops over it |
| 39 | 1 Dec | LocalSend drop widget on the desktop |
| 38 | 29 Nov–1 Dec | Dock hide delay 5.5 → 2.67 s (measured: starts sinking at 2.84 s); the menu eye is animated (Big Brother Eye) |
| 36–37 | 28 Nov | Dock code restored to Stage 28, then each request re-applied with an automated pointer test: 10 px float, centred icons, 5.5 s hide delay, no hover jitter. GTK4 apps get traffic-light buttons. An always-auto-hide dock is not possible yet |

---

## 5. Shortcuts and commands

| Keys / command | Action |
|---|---|
| Super | App menu |
| Super+Space / Win+S | Search apps (Spotlight style) |
| Super+D | Show the desktop (same as the button at the right end of the top bar) |
| Super+Alt+L | Looking Glass (Cinnamon's debugger; was Super+L) |
| Win+Shift+S / PrtSc | Screenshot of an area to the clipboard |
| Win+PrtSc / Alt+PrtSc | Full screen to a file / active window to the clipboard |
| Win+L | Lock the screen |
| Win+W | Show the widgets |
| Win+R / Win+I / Win+A | Run / Settings / Control Center |
| Win+↑ / Win+↓ | Maximize / restore, then minimize |
| Win+M / Win+Shift+M | Minimize all / bring them back |
| Win+Tab / Ctrl+Win+←→ | All windows / switch workspace |
| Ctrl+Shift+Esc | System Monitor (Task Manager) |
| Ctrl+Alt+Esc | Restart Cinnamon when the screen is stuck (not an everyday shortcut) |
| `glass-appearance toggle` | Switch light/dark |
| `glass-preset ziuus` / `glass-preset classic` | Switch the glass style |
| `glass-standby` | Open the StandBy clock |
| `glass-widgets-editor` | Open the Widgets app |
| `glass-profile gaming` / `daily` / `status` | Manual Gaming Mode |
| `bash ~/liquid-glass-project/scripts/phase6-verify.sh` | Read-only health check of the whole setup |

StandBy and sleep settings live in `~/.config/glass-standby/config.json`:
- `standby_min`: idle minutes before StandBy;
- `sleep_min`: idle minutes before sleep;
- `ignore_inhibitors`: apps whose sleep inhibitors are ignored;
- `face`: the StandBy face.

---

## 6. System-level changes (sudo, password typed by the user)

| Change | Undo |
|---|---|
| Steam (`steam-installer`) + 32-bit packages, GameMode | `sudo apt remove steam-installer`, or restore Timeshift |
| udev rule ignoring the dead Seagate disk | `sudo rm /etc/udev/rules.d/90-liquid-glass-ignore-dead-disk.rules`, then reboot |
| GPU fan hook after sleep | `sudo rm /usr/lib/systemd/system-sleep/liquid-glass-gpu-fan` |
| Services off: cups-browsed, touchegg, ModemManager, kerneloops; cups on demand (socket and path active) | `bash scripts/stage26-ram-trim-rollback.sh` |

Everything else is user-level, without sudo.

---

## 7. Backup and rollback

- On the machine, `backup/` holds a backup taken before every stage (not in this repository). Nothing is deleted automatically.
- Timeshift snapshots: `2026-11-26_18-01-02` (before any change) and `2026-11-26_18-44-15` (before Steam).
- Back to the original look: the Stage 0 restore commands at the end of the CHANGELOG. Tested and working (Stage 21).
- One part at a time: the *Rollback* column in every CHANGELOG table.

---

## 8. Problems found and fixed

| Problem | Cause | Fix |
|---|---|---|
| Cinnamon crashed while testing Gaming Mode | Compiz windows effect + UPower when switched off without a restart | Gaming Mode no longer touches Compiz |
| A "Welcome" notification after every game | An extension thought it had just been installed | `glass-profile daily` clears its `new-install` flag |
| Dock icons "beat" | The dock rebuilt every icon twice a second | Dock patch |
| Menus not blurred at all (since Stage 13) | Blur type 10 does not work on menus | Type 8 instead |
| Menu resize at 4 fps | A CSS shadow recomputed on the CPU at every size | Shadow removed, blur paused while resizing: ~50 fps |
| The dock only faded instead of rising | Cinnamon's own panel auto-hide came back on and fought the dock | Switched off; the dock handles it |
| Suspend did not work | A dead 500 GB Seagate disk (0 bytes) refused to sleep | Ignored with a udev rule |
| GPU fan at full speed after sleep | amdgpu (Polaris) does not re-install the fan curve | systemd hook after waking |
| Video thumbnails odd on the lock screen | The round-avatar style also hit media images | Styles separated; covers get a glass frame |
| Printing would stop after a reboot | Disabling cups.service also disabled its socket | Socket and path re-enabled |
| Minimize/restore at ~33 fps | Magic Lamp redrew every window each frame and lost its first frames to a busy main loop | Own clock from the first frame, redraw only its own clone |
| Maximize stretched window contents | Cinnamon scales the new window from the old size | Glass Motion reveals the window with a moving clip instead |
| Hover jitter on the dock | Icons pumped while the dock was still rising; a 14 px float made the dock lose control of the panel | Magnification paused while the dock moves; 10 px float |

**Incidents caused by the assistant** (all in the CHANGELOG):
- A test click hit the "Show the desktop" button (Stage 14). Restored.
- A click test of the Widgets app landed in the Claude app's sidebar and switched it to another chat (Stage 28). Nothing was typed or sent. On-screen click tests now check the active window first and are no longer used for that app.
- Repeated hot reloads of the dock (Stages 32–35) left the top bar and dock as full-width bars, stopped the dock from hiding, and froze Cinnamon twice. Fixed by restoring the dock and restarting Cinnamon (Stages 36–37); dock changes now go through one Cinnamon restart.

---

## 9. Not done, or left out on purpose

| Item | Status |
|---|---|
| RaceRoom test | The 75 GB update had not finished. Let Steam download it, then play with Proton Experimental |
| Lock-screen cover frame | Not seen live yet (needs a locked screen while a video plays) |
| Dock that always auto-hides | The dock extension stops managing the panel in that mode; cause not found yet |
| Heroic, MangoHud, Gamescope | Optional; not installed |
| Weather widget | Needs a location and a weather service, so it waits for permission |
| Login screen (LightDM) | Not changed (needs sudo) |
| Dynamic Island | Not built; music controls are in the widget and the sound applet |

---

## 10. Project folder map (`~/liquid-glass-project`)

| Folder / file | Contents |
|---|---|
| `SUMMARY.md` | This file |
| `README.md` | Everyday use, shortcuts, troubleshooting |
| `CHANGELOG.md` | Every change, with its rollback |
| `INVENTORY.md` | Versions, sources, locations, system changes |
| `PHASE2_DESIGN.md` | The original design and why each component was chosen |
| `extensions/`, `applets/`, `desklets/`, `apps/`, `standby/`, `theme/` | Code written for this project |
| `scripts/` | Every stage script, installers, tests and diagnostics |
| `backup/`, `downloads/`, `reports/`, `screenshots/` | On the machine only (backups, reviewed downloads with checksums, probe output, test screenshots) |
