# Liquid Glass project: change log

Every package, repository, file, setting and service changed, newest last.
Backups are never deleted automatically.

## Baseline (2026-11-26, before any change)

- Linux Mint 22.3, Cinnamon 6.6.9, X11, kernel 7.0.0-43-generic, Mesa 25.2.8
- Display 1366x768 @ 59.86 Hz (DisplayPort-2)
- GPU idle load 0 % (10 s sample), VRAM in use 725 MiB
- Extensions on: BlurCinnamon@klangman 2.6.0, compiz-windows-effect@hermes83.github.com 2
- Panel: one bottom panel, 45 px, intellihide
- Themes: GTK WhiteSur-Dark, shell Mint-Y-Dark-Aqua, WM Mint-Y, icons Pebble-Slate, cursor Yaru, font Inter Display Medium 10

## Stage 0: backups (2026-11-26)

| Time | Change | sudo | Rollback |
|---|---|---|---|
| 17:59 | Created `~/liquid-glass-project/` (design doc, scripts, backups). Settings were not touched | No | `rm -r ~/liquid-glass-project` (not recommended) |
| 17:59 | Settings backup: `backup/stage0-20261126-175933/` (full dconf dump, Cinnamon extensions + their settings, gtk-3.0, autostart, package inventory, 222 files with SHA-256 checksums, verified OK) | No | n/a, this *is* the rollback source |
| 18:01 | Timeshift on-demand snapshot `2026-11-26_18-01-02` "pre-liquid-glass (stage 0)", tag O, rsync, verified in `/timeshift/snapshots` | Yes (typed by user) | Restore from the Timeshift GUI |

## Stage 1: wobbly windows off (2026-11-26 18:03)

| Change | sudo | Rollback |
|---|---|---|
| Removed `compiz-windows-effect@hermes83.github.com` from `org.cinnamon enabled-extensions`. Its files are kept in `~/.local/share/cinnamon/extensions/` | No | `gsettings set org.cinnamon enabled-extensions "['BlurCinnamon@klangman', 'compiz-windows-effect@hermes83.github.com']"` |

## Stage 2: Blur Cinnamon 2.6.0 → 2.7.1 + Liquid Glass (2026-11-26 18:03–18:05)

Source: official Cinnamon Spices zip, SHA-256 `a9e54640…ffd4ce`, saved as `downloads/BlurCinnamon@klangman-2.7.1.zip`.
Reviewed: code identical to `linuxmint/cinnamon-spices-extensions` master; no network access, no file writes, and the only spawned commands open its own settings window.

| Change | sudo | Rollback |
|---|---|---|
| Replaced `~/.local/share/cinnamon/extensions/BlurCinnamon@klangman` (2.6.0 moved to `backup/stage2-20261126-180310/BlurCinnamon@klangman-2.6.0`) | No | Disable the extension, swap the folder back, restart Cinnamon (Ctrl+Alt+Esc) |
| Cinnamon auto-upgraded the extension's settings file to the 2.7.1 schema. Pre-upgrade copy in `backup/stage2-20261126-180310/blur-settings-2.6.0` | No | Copy it back |
| Applied the Daily profile (`scripts/blur-daily-profile.py`): Liquid Glass dynamic on panel, notifications, Alt-Tab, OSD; Dual Kawase dynamic on menus and tooltips; cool dark tint, 28 % (menus 45 %); dispersion 0.04; mirror edges; OSD blur on; window blur off; opaque when maximized/fullscreen. Previous file: `backup/blur-settings-20261126-180448.json` | No | Disable the extension, copy the backup JSON back, re-enable |

Verification: Cinnamon running, extension loaded in 108 ms, no JS errors. GPU idle about 1–4 % (brief repaint spikes), VRAM 370 MiB (725 MiB before the Cinnamon restart).

## Stage 3: shell + window-border theme (2026-11-26 18:07)

| Change | sudo | Rollback |
|---|---|---|
| `org.cinnamon.theme name`: `Mint-Y-Dark-Aqua` → `WhiteSur-Dark` (already in `~/.themes`, nothing downloaded) | No | `gsettings set org.cinnamon.theme name 'Mint-Y-Dark-Aqua'` |
| `org.cinnamon.desktop.wm.preferences theme`: `Mint-Y` → `WhiteSur-Dark`, so window borders match the GTK theme. Button layout unchanged (right side) | No | `gsettings set org.cinnamon.desktop.wm.preferences theme 'Mint-Y'` |

Previous values: `backup/stage3-*/previous-themes.txt`. Screenshots: `screenshots/stage3-before.png`, `stage3-after.png`.
Verification: Cinnamon running, theme CSS loaded from `~/.themes/WhiteSur-Dark/cinnamon/`, no JS errors.

## Stage 4: top bar + centered floating dock (2026-11-26 18:11)

Source: Centered Cinnamon Dock 1.2, official Spices zip SHA-256 `dd52210c…f035e79e`, saved as `downloads/centered-cinnamon-dock@mostlynick3-1.2.zip`.
Reviewed: identical to the official `linuxmint/cinnamon-spices-extensions` repo; no network access, no commands run, writes only its own settings. Metadata lists Cinnamon 6.4 (we run 6.6.9): it loaded without errors.

| Change | sudo | Rollback |
|---|---|---|
| Installed `~/.local/share/cinnamon/extensions/centered-cinnamon-dock@mostlynick3` and enabled it | No | Remove it from `enabled-extensions`, delete the folder |
| Created its settings: dock on `monitor0_bottom` only; hide when the focused window is maximized/fullscreen; float 6 px; hover magnification 1.25×; 250 ms animations; first-run dialog skipped (`scripts/dock-settings.py`) | No | Delete `~/.config/cinnamon/spices/centered-cinnamon-dock@mostlynick3/` |
| `panels-enabled` `['1:0:bottom']` → `['1:0:bottom', '2:0:top']`; `panels-height` → `['1:50', '2:28']`; `panels-autohide` `['1:intel']` → `['1:false', '2:false']` (the dock does the hiding) | No | `dconf load` below |
| `enabled-applets`: menu → top-left; clock → top-centre; tray, display, network, sound, notifications, show-desktop corner → top-right; grouped window list → dock centre. Separator applet removed. Instance IDs unchanged, so applet settings are kept | No | `dconf load` below |
| `panel-zone-symbolic-icon-sizes`: added 16–18 px symbolic icons for the top bar | No | `dconf load` below |

Full rollback:
```bash
gsettings set org.cinnamon enabled-extensions "['BlurCinnamon@klangman']"
dconf load /org/cinnamon/ < ~/liquid-glass-project/backup/stage4-20261126-181140/dconf-org-cinnamon.ini
```
Verification: Cinnamon running, both extensions loaded (dock 22 ms), 0 JS errors, settings kept through Cinnamon's upgrade step, GPU idle 0 %. Screenshot `screenshots/stage4-after.png` shows the top bar and the floating glass dock.

## Tweaks after Stage 4 (user requests, 2026-11-26 18:19)

| Change | sudo | Rollback |
|---|---|---|
| Wobbly windows back on: `compiz-windows-effect@hermes83.github.com` re-added to `enabled-extensions` (user likes it; old settings kept). Reverses Stage 1 | No | Remove it from `enabled-extensions` |
| New shell theme `~/.themes/LiquidGlass-Dark` = copy of WhiteSur-Dark's `cinnamon/` + `theme/liquidglass-overrides.css` appended (rounded 12 px dock tiles, no blue underline, rounded preview pop-up). `org.cinnamon.theme name` → `LiquidGlass-Dark`. WhiteSur-Dark itself unchanged. Note: future WhiteSur updates won't flow into this copy until it's rebuilt | No | `gsettings set org.cinnamon.theme name 'WhiteSur-Dark'` |
| Menu logo: `menu@cinnamon.org/0.json` `menu-icon` `linuxmint-logo-ring-symbolic` → `view-app-grid-symbolic` | No | Copy `backup/tweaks-a-20261126-181925/menu-0.json` back and restart Cinnamon, or right-click the menu → Configure → icon |
| Cinnamon restarted once (windows kept) | No | n/a |

Verification: Cinnamon running, all 3 extensions loaded, LiquidGlass-Dark CSS loaded with 0 errors; screenshot `screenshots/tweaks-a-after.png` shows rounded dock tiles and the grid icon.

## Stage 5: window animations (2026-11-26), no change

Cinnamon 6.6 offers only `traditional`, `fly`, `fade` or `none` for open/close/minimize. The current `traditional` (scale + fade) is already the closest to iOS, at speed 1. Nothing changed. Fancier open/close effects would need Burn My Windows (installed but disabled, 1.0.4; 1.2.1 is available), which is optional for Phase 4.

## Stage 6: rounded window corners (2026-11-26 18:25)

Source: Rounded Corners 1.0.2 (klangman), official Spices zip SHA-256 `0f3e9570…f9e01c8e484`, saved as `downloads/RoundedCorners@klangman-1.0.2.zip`.
Reviewed: identical to the official repo; no network, no commands; it only reads GTK theme CSS to match border colours.
Known issue (README): a bounded VRAM leak on Cinnamon < 6.8 (cached, limited to the number of open windows), fixed automatically on Cinnamon 6.8. Watch VRAM in Mission Center.

| Change | sudo | Rollback |
|---|---|---|
| Installed `~/.local/share/cinnamon/extensions/RoundedCorners@klangman` and enabled it (after the other 3) | No | Remove it from `enabled-extensions` (command below) |
| Settings (`scripts/rounded-settings.py`): all windows rounded at 12 px (= WhiteSur radius), maximized skipped, fullscreen never rounded (built in), matched borders, soft shadow 40 % focused / 22 % unfocused | No | Delete `~/.config/cinnamon/spices/RoundedCorners@klangman/` |

```bash
gsettings set org.cinnamon enabled-extensions "['BlurCinnamon@klangman', 'centered-cinnamon-dock@mostlynick3', 'compiz-windows-effect@hermes83.github.com']"
```
Verification: loaded in 39 ms, 0 JS errors, Firefox bottom corners visibly rounded with a shadow (`screenshots/stage6-after.png`). VRAM 375 → 397 MiB. Not yet tested by me: wobbly + rounded together while dragging, GNOME Terminal's bottom row.

## Stage 7: gaming profile (2026-11-26 18:27)

| Change | sudo | Rollback |
|---|---|---|
| Installed `~/.local/bin/glass-profile` (source `scripts/glass-profile`): `gaming` saves state to `~/.local/state/glass-profile/`, turns off Blur Cinnamon + Rounded Corners and window animations, sets `org.cinnamon.muffin unredirect-fullscreen-windows true`; `daily` restores exactly the saved values | No | `glass-profile daily`, then `rm ~/.local/bin/glass-profile` |
| Created `~/.config/gamemode.ini` (no previous file): `[custom] start=glass-profile gaming`, `end=glass-profile daily`, timeout 10 s. Restarted the `gamemoded` user service | No | `rm ~/.config/gamemode.ini` |

Use: launch games with GameMode (Steam launch option `gamemoderun %command%`; Heroic/Lutris have a GameMode toggle). Manual: `glass-profile gaming` / `glass-profile daily` / `glass-profile status`.

### ⚠ Incident: Cinnamon crash during the Stage 7 test (18:28:09)

- **What:** Cinnamon segfaulted ~8 s after the first `glass-profile gaming`. cinnamon-launcher started Fallback Mode (Metacity + MATE panel); the user clicked "Restart Cinnamon" and the normal desktop came back with all settings intact. No data lost.
- **Cause (from `coredumpctl info 2101`):** SIGSEGV in `libupower-glib` `g_object_unref`, called from cjs garbage collection. Of the extensions switched off, only **Compiz windows effect** creates a `UPowerGlib.Client` (+ display device) in `enable()` and never releases it in `disable()`; when its objects were garbage-collected, libupower 1.90.3 crashed. Blur Cinnamon's UPower code is commented out; Rounded Corners doesn't use UPower. Earlier toggles of Compiz windows effect were each followed immediately by a Cinnamon restart, which is why they didn't crash.
- **Fix:** the `glass-profile` gaming list no longer touches Compiz windows effect (wobbly costs nothing unless a window is dragged). Fixed script installed 18:3x; `HEAVY=(BlurCinnamon RoundedCorners)`.
- **Advice:** don't switch Compiz windows effect off from the Extensions screen while logged in. If you want it off, switch it off and then restart Cinnamon (Ctrl+Alt+Esc) straight away, or log out and back in.
- Crash report copy: `/tmp/claude-1000/cinnamon-crash-2101.txt` (temporary); the full core dump stays in `coredumpctl`.
- **Retest after the fix (18:32–18:34, `scripts/stage7-retest.sh`): PASSED.** Manual gaming → 30 s → manual daily → 30 s → GameMode fake game 35 s (auto gaming, wobbly kept on) → exit (auto daily) → 30 s. Cinnamon PID 22831 unchanged throughout, no new core dumps, final state = full daily profile.

## Phase 5: gaming audit (2026-11-26 18:36), read-only

| Change | sudo | Rollback |
|---|---|---|
| Mounted `/dev/sdc3` ("Main place for games and data", NTFS) **read-only** with `udisksctl mount -o ro` at `/media/$USER/Main place for games and data`. Nothing written | No (polkit) | `udisksctl unmount -b /dev/sdc3` |

Found: Steam library (RaceRoom Racing Experience 211500, 70.2 GB; skate. 3354750, 8.2 GB, both with a paused update), Xbox app Minecraft for Windows (Bedrock). The official Minecraft Launcher (Java Edition) is already installed natively on Linux.
ProtonDB (2026-11-26): RaceRoom **Gold** (66 reports); skate. **Borked** (EA Javelin kernel anti-cheat refuses Wine/Proton; EA officially doesn't support Linux).
Steam via apt (simulated only): 199 new packages (mostly 32-bit libraries), 38 upgrades that are already-pending Ubuntu updates (Mesa 25.2.8 ubuntu0.24.04.2 → .5, systemd 8.18 → 8.19, expat, elfutils), 0 removals.

## Phase 5: Steam install (2026-11-26 18:44)

| Change | sudo | Rollback |
|---|---|---|
| Timeshift on-demand snapshot `2026-11-26_18-44-15` "pre-steam (phase 5)" | Yes (user) | Timeshift GUI |
| `apt-get install steam-installer` (Ubuntu noble/multiverse 1:1.0.0.79~ds-2): 199 new packages (Steam libs, 32-bit runtime incl. `mesa-vulkan-drivers:i386`, `libgl1-mesa-dri:i386`), 38 upgrades (already-pending Ubuntu updates: Mesa 25.2.8 ubuntu0.24.04.2 → .5, systemd 255.4-1ubuntu8.18 → .19, expat, elfutils, …), 0 removed. Log: `backup/steam-apt-install.log` | Yes (user) | `sudo apt-get remove steam-installer steam-libs steam-libs-i386` (the upgrades stay; they are normal Ubuntu updates), or restore the snapshot |
| Copying RaceRoom (71 GB) read-only drive → `~/SteamStaging/steamapps/` (`scripts/copy-raceroom.sh`) | No | `rm -r ~/SteamStaging` |

Not helped with: running torrented game copies (user request declined: copyright).

## Phase 5: RaceRoom moved into the Linux Steam library (2026-11-26 20:54)

Copy verified: 16,536 files / 71,936 MiB on both sides. The Debian `steam-installer` keeps its data in `~/.steam/debian-installation` (not `~/.local/share/Steam`).

| Change | sudo | Rollback |
|---|---|---|
| `scripts/move-raceroom.sh`: with Steam closed, moved `raceroom racing experience` + `appmanifest_211500.acf` from `~/SteamStaging` to `~/.steam/debian-installation/steamapps/` (same filesystem); removed the empty `~/SteamStaging` | No | Uninstall the game in Steam, or `rm -r` the folder + manifest. Original on the Toshiba drive was never written to |

Pending: user sets Proton + `gamemoderun %command%`, Steam verifies and finishes the paused update, user tests.

## Stage 8: macOS-style dock effects (2026-11-26 20:59)

The dock's built-in zoom (1.25×, centred, single icon) was barely visible. Replaced with a small extension written for this machine: `extensions/mac-dock-fx@liquid-glass` (reviewed source, user-level, ~230 lines).

- Magnification: icons grow up to 1.55× **upward** (pivot at the bottom), with a cosine falloff over ±2.3 icon widths, and neighbours spread so nothing overlaps. Smoothed at 60 fps only while the pointer is over the dock; idle otherwise.
- Launch bounce: clicking a pinned app that is not open bounces its icon (up to 3 times, stops as soon as its window appears). Replaces the window list's own small "scale" pulse while the extension is on.
- Only touches visual scale/translation of the icons; `disable()` resets them and restores the original launch animation.

| Change | sudo | Rollback |
|---|---|---|
| Dock setting `monitor0_bottom.zoomEnabled` true → false | No | Copy `backup/stage8-20261126-205909/centered-cinnamon-dock@mostlynick3.json` back, restart Cinnamon |
| Installed `~/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass` and added it to `enabled-extensions` | No | Remove it from Extensions (or `gsettings set org.cinnamon enabled-extensions "$(cat backup/stage8-20261126-205909/enabled-extensions.txt)"`), then delete the folder |

Tuning constants are at the top of `extension.js` (`MAX_SCALE`, `RANGE`, `SMOOTH_MS`, `BOUNCE_HEIGHT`, `MAX_BOUNCES`).
Cinnamon restarted cleanly; extension loaded with no JS errors. Screenshot test inconclusive (a window covered the dock): user checks by hand.

## Stage 8b: crisp magnified icons, dock pop-up, no dock over games (2026-11-26 21:05)

User feedback: magnified icons looked blurry; wanted a pop-up animation when the hidden dock appears; the dock must not pop up while gaming (old Minecraft annoyance).

| Change | sudo | Rollback |
|---|---|---|
| Mac Dock FX 1.1: each dock icon is loaded at 1.55× resolution (48 → 75 px) but kept at its 48 px layout size, so magnified icons are sharp. Re-checked every 3 s and on hover because the window list rebuilds icons | No | Disable Mac Dock FX (puts icon sizes back) |
| **Patched the third-party dock** `~/.local/share/cinnamon/extensions/centered-cinnamon-dock@mostlynick3/6.4/extension.js` (copy in `extensions/centered-cinnamon-dock-patched.js`): (1) when the dock appears, the icons rise from below with a small overshoot (`EASE_OUT_BACK`) while it fades in, and sink when it hides; (2) over a **fullscreen** window, or while the gaming profile is on, hovering the bottom edge no longer reveals the dock (menus still can); (3) `disable()` resets the icon boxes | No | `cp backup/stage8b-20261126-210505/dock-extension.js.orig ~/.local/share/cinnamon/extensions/centered-cinnamon-dock@mostlynick3/6.4/extension.js`, restart Cinnamon. A Spices update of the dock overwrites the patch: re-apply from the patched copy |

Dock behaviour unchanged otherwise: it still hides only when a maximized/fullscreen window is focused ("intellihide").

## Stage 8c: dock icon "beat" fix (2026-11-26 21:20)

User report: hovering one dock icon made it pulse ("nge-beat"). Reproduced with a scripted pointer (python3-xlib XTest, pointer put back afterwards) and debug logs: the magnified icon dropped from 1.55× to ~1.36× every ~0.5 s.

Root cause: the dock's 500 ms size monitor called `checkAndApplyStyle(force)`, which tells every dock applet "panel height changed". The window list answers that by **rebuilding every icon**, twice a second, forever. That relayout briefly reported bogus icon geometry (the pulse) and also threw away the high-resolution icons from Stage 8b.

| Change | sudo | Rollback |
|---|---|---|
| Dock patch: from the size monitor, notify applets only when the panel height really changed (`state.lgAppletHeight`). Other callers unchanged | No | Restore `backup/stage8b-20261126-210505/dock-extension.js.orig` |
| Mac Dock FX 1.2: only trusts icon geometry from a finished allocation, falls back to the last good values; optional debug log when `~/.cache/mac-dock-fx-debug` exists | No | Disable Mac Dock FX |

Verified: 8 s hover on one icon holds 1.55× steady (no dips), and 0 icon rebuilds during the test (was 2 per second). Side benefit: the window list no longer rebuilds icons twice a second while the dock is visible.

## Stage 9 (Phase 4): Control Center applet (2026-11-26 21:09)

`applets/control-center@liquid-glass` (own code, user-level), on the top bar right of Notifications. Every tile is a real control:

| Tile | What it does |
|---|---|
| Wi-Fi | `nmcli radio wifi on/off`; shows the connected network |
| Do Not Disturb | `org.cinnamon.desktop.notifications display-notifications` |
| Night Light | `org.cinnamon.settings-daemon.plugins.color night-light-enabled` (handled by csd-color) |
| Gaming Mode | `glass-profile gaming/daily` (same as GameMode does automatically) |
| Screenshot / Display / Settings | `gnome-screenshot -i`, `cinnamon-settings display`, `cinnamon-settings` |
| Sound | PipeWire default output volume slider + mute (`wpctl`) |

Not included (no hardware or no real backend): Bluetooth, screen brightness (desktop monitor), AirDrop-style sharing.

| Change | sudo | Rollback |
|---|---|---|
| Installed `~/.local/share/cinnamon/applets/control-center@liquid-glass`, added `panel2:right:6:control-center@liquid-glass:20` (cornerbar moved to position 7) | No | `gsettings set org.cinnamon enabled-applets "$(cat backup/stage9-20261126-210946/enabled-applets.txt)"`, delete the folder |

Applet loaded with no JS errors. The popup was not opened in testing: user checks it.

## SoulSync music app (2026-11-26 21:32), user request

Source: https://github.com/itslokeshx/SoulSync (MIT). The README's v5.1.2 `.deb` link on SourceForge returns 404; the newest Linux build is **v5.1.1** on the official GitHub release (`SoulSync_5.1.1.deb`, 120,448,272 bytes, sha256 `dc579524a59e1ff0da6c5a6fbc75307063a3db7b71ccd083f132f14d4a96dbd4`, kept in `downloads/soulsync/`).

Review before install:
- `postinst`/`postrm` are the stock electron-builder scripts (symlink, chrome-sandbox mode, AppArmor `unconfined`+`userns` profile, desktop/mime database refresh). Nothing else.
- `electron/main.cjs` and `electron/preload.cjs` inside `app.asar` are **byte-identical** to the GitHub source (read with `scripts/asar-read.py`, nothing executed). `contextIsolation` on, `nodeIntegration` off, preload exposes only `isElectron` and `platform`.
- The app shows the bundled web build and talks to the project's cloud backend (Render), Google sign-in and JioSaavn API. Accounts and listening data live on their servers.
- Ships **Electron 35.7.5 / Chromium 134**, which no longer gets upstream security fixes. Acceptable for a music app that only loads its own bundle, but it is older than Firefox; prefer the website if that matters.

| Change | sudo | Rollback |
|---|---|---|
| Unpacked (not `dpkg -i`) to `~/.local/opt/SoulSync` (599 MB): no package scripts ran as root, `chrome-sandbox` not setuid. Chromium sandbox uses user namespaces (allowed: `apparmor_restrict_unprivileged_userns = 0`) | No | `rm -r ~/.local/opt/SoulSync` |
| Launcher `~/.local/share/applications/soulsync.desktop` (Exec/TryExec point at the user copy; `StartupWMClass` fixed to `soulsync` so the dock shows the right icon), icon `~/.local/share/icons/hicolor/scalable/apps/soulsync.svg`, symlink `~/.local/bin/soulsync` | No | Delete those 3 files |
| Settings/cache the app creates: `~/.config/SoulSync` | No | `rm -r ~/.config/SoulSync` |

Test: launched, main window "SoulSync – Your music. Personalized. Together." opened and loaded content; no errors in `reports/soulsync-first-run.log`. If a future kernel/Mint update sets `apparmor_restrict_unprivileged_userns=1`, this user-level copy will not start: then install the `.deb` normally with `sudo apt install ./SoulSync_5.1.1.deb`.

## Phase 6: final verification and docs (2026-11-26 21:24)

- `scripts/phase6-verify.sh` (read-only) → `reports/phase6-verify-20261126-212425.txt`: all checks OK, 0 JS errors in the session log, Stage 0 backup checksums verify, 7 Timeshift snapshots present, game drive still read-only.
- Idle cost vs baseline: GPU 6 % (was 0 %; the dynamic Liquid Glass blur), VRAM 676 MiB (was 725 MiB). 1366x768 @ 59.86 Hz unchanged.
- One Cinnamon crash in the session (18:28, compiz + UPower during the Stage 7 test, fixed and retested). None since.
- `README.md`: how to use, gaming, troubleshooting, three levels of rollback, folder map.
- Open item: RaceRoom still shows `StateFlags 1542` until the user sets Proton in Steam and lets it verify/update.

## Stage 10: macOS polish (2026-11-26 21:57)

| Change | sudo | Rollback |
|---|---|---|
| Window buttons on the left in macOS order (`close,minimize,maximize:`), `org.cinnamon.desktop.wm.preferences` and `org.gnome.desktop.wm.preferences button-layout` (was `:minimize,maximize,close`) | No | `gsettings set ... button-layout ':minimize,maximize,close'` (both schemas) |
| Cursor theme `WhiteSur-cursors` (github.com/vinceliuice/WhiteSur-cursors @ e190baf, GPL-3.0; data only: X11 cursors, relative symlinks, SVGs; their `install.sh` only copies `dist`, so `dist` was copied directly, kept in `downloads/whitesur-cursors/`) installed to `~/.local/share/icons/WhiteSur-cursors`; set in `org.cinnamon.desktop.interface` and `org.gnome.desktop.interface` (was `Yaru`) | No | Set `cursor-theme 'Yaru'` in both schemas, delete the folder |
| "Spotlight": menu hotkey `Super_L::Super_R` → `Super_L::Super_R::<Super>space` (menu opens with the search box focused). Freed `<Super>space` from input-source switching (only one layout, `us`): `switch-input-source` → `['XF86Keyboard']`, backward → `['<Shift>XF86Keyboard']` | No | Restore from `backup/stage10-20261126-215709/` (`settings-before.txt`, `0.json`), restart Cinnamon |

Tested: Super+Space sent with XTest opened the menu with search focused (ibus, which also lists `<Super>space`, did not interfere). Screenshot shows traffic-light buttons on the left. Some apps pick up the new cursor only after they restart; everything does after the next login.

## Stage 11: WhiteSur icon theme (2026-11-26 22:06), user request

Source: github.com/vinceliuice/WhiteSur-icon-theme @ 73d8040 (2026-09-10), GPL-3.0, reviewed copy in `downloads/whitesur-icons/`. Its `install.sh` was read in full: it only copies its own SVGs into `~/.local/share/icons/WhiteSur{,-light,-dark}`, recolours those copies with `sed`, makes symlinks and runs `gtk-update-icon-cache`. Run as the normal user; no SVG contains `<script>`.

| Change | sudo | Rollback |
|---|---|---|
| Installed `WhiteSur`, `WhiteSur-dark`, `WhiteSur-light` (102 MB) in `~/.local/share/icons`; fallback list changed from `hicolor,breeze` (breeze not installed) to `Mint-Y,Adwaita,hicolor` | No | `bash downloads/whitesur-icons/install.sh -r` (removes only WhiteSur* icon folders, not the cursors) |
| Icon theme `Pebble-Slate` → `WhiteSur-dark` (`org.cinnamon.desktop.interface` and `org.gnome.desktop.interface`) | No | `gsettings set org.cinnamon.desktop.interface icon-theme 'Pebble-Slate'` and the same for `org.gnome.desktop.interface` (backup: `backup/stage11-20261126-220548/`) |
| Control Center applet: own two-toggle glyph `control-center-symbolic.svg` (macOS-style, drawn for this project) instead of the theme's gear | No | Delete the SVG; the applet falls back to `preferences-system-symbolic` |

Checked on screen: Files shows the Finder icon, Firefox/Terminal/App Store/Calculator/Calendar in macOS style, top-bar status icons follow WhiteSur, Control Center shows the toggle glyph. Apps WhiteSur has no icon for keep their Mint-Y / own icon (e.g. Discord, Minecraft, Claude, SoulSync).

## Apps round 2 (2026-11-26 22:15 – 23:30), user request

Network note: the PC is online through **USB tethering from a phone** (`enxaec8cbbf60aa`, mobile carrier IPv6 with DNS that maps IPv4 into `fd00:aa:bb:2230::/96`). Downloads were slow and sometimes timed out, so every download was resumable and verified.

### Openmusic → not possible; replaced SoulSync with Pear Desktop
- github.com/OatsCG/Openmusic is an iOS/macOS SwiftUI app (100 % Swift, Xcode project, App Store only, no releases). It cannot run on Linux.
- From the user's list (github.com/chayotic/Open-Source-Music-Streaming-Apps → Linux streaming clients) picked **Pear Desktop** (github.com/pear-devs/pear-desktop, MIT, 34k stars, v3.12.1 of 2026-11-15): the official YouTube Music website in a desktop app with plugins.

| Change | sudo | Rollback |
|---|---|---|
| Removed SoulSync: `~/.local/opt/SoulSync`, `~/.config/SoulSync`, its launcher, icon and `~/.local/bin/soulsync` (the `.deb` stays in `downloads/soulsync/`) | No | `bash scripts/install-soulsync.sh` |
| Pear Desktop `YouTube-Music-3.12.1.AppImage` (SHA-512 matches the release's `latest-linux.yml`) → `~/.local/opt/pear-desktop/YouTube-Music.AppImage`, launcher `com.github.th-ch.youtube-music.desktop` ("YouTube Music", keywords Pear), icon 512 px. Chromium sandbox kept on (upstream launcher uses `--no-sandbox`) | No | Delete the folder, launcher and icon; settings in `~/.config/YouTube Music` |

Test: window "YouTube Music" opened, no sandbox errors.

### LocalSend 1.19.0
- First tried Flathub (`--user`): needed the 26.08 runtime (~1 GB, system only has 25.08) and timed out on the mobile link. The partial user runtimes and the user `flathub` remote were removed again; the user flatpak installation is empty, as before.
- Installed the official `LocalSend-1.19.0-linux-x86-64.deb` (24.6 MB, sha256 `f2cc2d1f…fe66` = GitHub release digest) unpacked at user level. Package scripts only create `/usr/bin/localsend_app`; not run.

| Change | sudo | Rollback |
|---|---|---|
| `~/.local/opt/localsend_app` (88 MB), launcher `org.localsend.localsend_app.desktop`, icons, `~/.local/bin/localsend_app` | No | Delete them; settings in `~/.local/share/org.localsend.localsend_app` |

Test: window opened; listening on TCP/UDP 53317 (ufw is disabled, nothing to open). Other devices must be on the same network.

### opencode → OpenCode 2
- Already installed: OpenCode **1.18.4** CLI in `~/.opencode/bin` with the PATH line in `~/.bashrc`.
- Reviewed both official installers (`downloads/opencode/install.sh` = v1, `install-v2.sh` = v2, sha256 in `SHA256SUMS`): download the official build (GitHub / npm `@opencode/cli-linux-x64`) into `~/.opencode/bin`, optional PATH line. Ran v2 with `--no-modify-path`.

| Change | sudo | Rollback |
|---|---|---|
| CLI 1.18.4 → **2.4.2** (`~/.opencode/bin/opencode`, plus `opencode2` shim). `.bashrc` unchanged | No | `cp backup/apps-20261126-231420/opencode-1.18.4 ~/.opencode/bin/opencode` (old config/data also in that folder) |
| **OpenCode Desktop 2.4.2** AppImage (from the product page, `opencode.ai/files/bin/2.4.2/…`, sha256 in `downloads/opencode/SHA256SUMS`) → `~/.local/opt/opencode-desktop/OpenCode.AppImage`, launcher `ai.opencode.desktop.desktop` (also handles `opencode://` links), icon. Sandbox kept on | No | Delete those files |

Test: OpenCode Desktop window opened (takes ~25 s on first start).

### Pear Desktop → Nuclear (2026-11-27), user request
Nuclear 1.56.4 (github.com/nukeop/nuclear, AGPL-3.0, release 2026-11-19), official `Nuclear_1.56.4_amd64.deb` (24.6 MB, sha256 `d3194979…d61a` = GitHub release digest). The package has no maintainer scripts; it is one binary + icon + launcher. Dependencies already installed (`gstreamer1.0-libav`, `libwebkit2gtk-4.1-0`, `libgtk-3-0t64`).

| Change | sudo | Rollback |
|---|---|---|
| Removed Pear Desktop (`~/.local/opt/pear-desktop`, `~/.config/YouTube Music`, launcher, icon); AppImage kept in `downloads/pear/` | No | `bash scripts/install-pear-replace-soulsync.sh` (also removes SoulSync again) |
| Nuclear → `~/.local/opt/nuclear/nuclear-music-player`, launcher `Nuclear.desktop`, icon 512 px, `~/.local/bin/nuclear-music-player` | No | Delete them; settings in `~/.config`/`~/.local/share` under `nuclear` |

Test: window "Nuclear Music Player" opened; MPRIS media controls register on D-Bus.

### RaceRoom
- Steam already uses Proton by default for this Windows-only game (Proton Experimental downloaded automatically); no forced compat tool needed.
- Launch option `gamemoderun %command%` written to `userdata/1506386069/config/localconfig.vdf` with Steam shut down (`steam -shutdown`), then Steam restarted with `-silent`. Backup `backup/steam-20261126-232637/`.
- **Update status:** the copied build (20571875) is years old. Steam's plan: download **75.1 GB**, reuse only 6.3 GB. Downloads were failing with connection timeouts on the phone tethering. Left to Steam; do it on Wi-Fi/LAN, not mobile data.

## Stage 12: MacTahoe + glass tuned toward ryohsuke1231/liquid-glass (2026-11-27 00:14), user choice

github.com/ryohsuke1231/liquid-glass is a GNOME Shell 46–51 extension (~1.2 MB TypeScript + GLSL against GNOME Shell internals); it cannot load in Cinnamon. User picked "MacTahoe + tune the glass" out of: tune / port its shader / GNOME session / switch to GNOME.

MacTahoe-gtk-theme (vinceliuice, MIT, commit 1e45e19, source in `downloads/mactahoe/`) is the theme used in that extension's screenshots and has a Cinnamon variant. Installer reviewed: its sudo paths are only for missing build dependencies (sassc, glib-compile-resources, xmllint, all present) and GDM/system installs; run as the normal user with `-c dark -o normal`.

| Change | sudo | Rollback |
|---|---|---|
| Installed `~/.themes/MacTahoe-Dark{,-hdpi,-xhdpi}` (GTK 2/3/4, Cinnamon, Metacity, …); removed the GNOME-only `gnome-theme-switcher` helper it adds | No | `cd downloads/mactahoe && ./install.sh -r` |
| GTK theme `WhiteSur-Dark` → `MacTahoe-Dark` (cinnamon + gnome schemas), window theme `WhiteSur-Dark` → `MacTahoe-Dark` | No | Values in `backup/stage12-20261127-001253/settings-before.txt` |
| `LiquidGlass-Dark` Cinnamon theme rebuilt from **MacTahoe-Dark**/cinnamon + `theme/liquidglass-overrides.css` (was WhiteSur-Dark based) | No | Previous theme in `backup/stage12-20261127-001253/LiquidGlass-Dark/` |
| Blur Cinnamon glass toward liquid-glass's defaults (clear, white-tinted, strong edge refraction): radius 14→6, tint `rgb(18,18,24)` 28 % → `rgb(255,255,255)` 14 %, strength 0.35→0.55, edge 18→26, rim 4→2.4, falloff 2.4→3.6, gloss 0.45→0.25, inner shadow 0.25→0.5, RGB fringing 0.04→0; menus: radius 20→12, opacity 45→38 | No | `cp backup/stage12-20261127-001253/BlurCinnamon-before.json ~/.config/cinnamon/spices/BlurCinnamon@klangman/BlurCinnamon@klangman.json`, restart Cinnamon |

Not reproducible here: their 1.5× saturation (Blur Cinnamon caps at 100 %), adaptive text contrast, glass clock/widgets, icon restyling, menus growing out of their button.
Checked on screen: dock is now light frosted glass, MacTahoe traffic-light window buttons, no JS errors. The top bar looks black only because the top of the current wallpaper is black.

## Stage 12c/12d: dock tuned to the Tahoe / liquid-glass reference (2026-11-27 00:21–00:30)

User: "not about clarity, it needs tuning with what exists now". Compared our dock with the extension's reference shots (`screenshots/reference/`): there, icons sit directly on the glass with a small dot under open apps, a thin bright rim and rounder corners; ours still had WhiteSur-era grey tiles, a heavy dark shadow and 12 px corners, and the dock label was hidden behind the magnified icon.

| Change | sudo | Rollback |
|---|---|---|
| Dock patch (`applyStyle`, all 4 style blocks): corners 12→18 px, `border: 1px solid rgba(255,255,255,0.22)` light rim, shadow `0 4px 12px /0.5` → `0 6px 22px /0.35` | No | `cp backup/stage12c-20261127-002148/dock-extension.js ~/.local/share/cinnamon/extensions/centered-cinnamon-dock@mostlynick3/6.4/extension.js` |
| Theme overrides: no tile/background behind dock icons in any state (incl. MacTahoe's `:active:hover`), softer attention glow, rounder previews | No | Previous theme in `backup/stage12c-20261127-002148/LiquidGlass-Dark/` |
| Window-list setting `enable-window-count-badges` true → false (no "2" badges) | No | `backup/stage12c-20261127-002148/grouped-window-list-2.json` |
| Mac Dock FX 1.3: running-app dots (own chrome layer, follow magnified icons, fade with the dock, hidden over fullscreen); dock labels centred above the magnified icon (`PanelItemTooltip.show` wrapped only for window-list items, restored on disable) | No | Disable Mac Dock FX, or restore `backup/stage12c-20261127-002148/mac-dock-fx/` |
| Dock icon size: panel 1 centre zone `0` (auto, 48 px) → `38` px, leaving room for the dots | No | `gsettings set org.cinnamon panel-zone-icon-sizes "$(cat backup/stage12d-*/panel-zone-icon-sizes.txt)"` |

Checked on screen (scripted hover): no tiles, dots under open apps, rim visible, Discord magnified with its label centred above it, no JS errors.

## Stage 13: one seamless glass shell (2026-11-27 00:28–00:31), user request "semua, seamless"

Goal: top bar, dock, menus (incl. Control Center), notifications, OSD and tooltips share one look: the same Liquid Glass effect, the same thin white light rim (`rgba(255,255,255,0.16–0.22)`), round corners and the same soft shadow.

| Change | sudo | Rollback |
|---|---|---|
| **Top bar = floating centred glass pill**, done by the same dock extension as the dock: `monitor0_top` enabled (shrinks to its content, centred, 4 px below the edge, no auto-hide, no zoom) | No | `cp backup/stage13-20261127-002842/centered-cinnamon-dock@mostlynick3.json ~/.config/cinnamon/spices/centered-cinnamon-dock@mostlynick3/`, restart Cinnamon |
| Dock patch: corner radius per edge (top pill 14 px = half its height, dock 18 px) | No | `backup/stage13-20261127-002842/dock-extension.js` |
| Mac Dock FX 1.4: invisible, non-reactive full-width chrome row (pill height + 2×4 px) with `affectsStruts`, because Cinnamon only makes struts for chrome touching the edge. Work area 0,28 → **0,36**: maximized windows stay below the pill. Hidden in fullscreen | No | Disable Mac Dock FX, or restore `backup/stage13-20261127-002842/mac-dock-fx/` |
| Theme overrides "unified glass surfaces": menus (MacTahoe's 75 % border-image replaced), OSD, notifications, tooltips → translucent dark glass (menus 58 %, OSD 40 %, notifications 45 %, tooltips 62 %) + light rim + 18/22/10 px corners + soft shadow | No | Previous theme in `backup/stage13-20261127-002842/LiquidGlass-Dark/` |
| Blur Cinnamon menus: Dual Kawase → **Liquid Glass** (same effect as panels), radius 12 → 22 (first 8, too see-through; text behind menus showed) | No | `backup/stage13-20261127-002842/BlurCinnamon@klangman.json` |

Checked: work area via `xprop -root _NET_WORKAREA`; screenshots of the pill, the menu and a test notification (glass + rim visible). The user was using the PC during the test, so scripted key presses/pointer moves were stopped; the menu after the readability fix and the volume OSD were not captured.

## Stage 14: unattended polish while the user was away (2026-11-27 00:33–00:50)

The user asked me to keep optimizing on my own and to restyle the lock screen.

### Measurements (read-only)
- **Idle cost is fine:** GPU 30 s average **0 %** (max 2 %) with the desktop idle. The 17 % seen in Stage 13 was measured while the user was working. No optimization needed: the dynamic glass only re-renders when something behind it changes.
- `cinnamon` RSS 255 MiB, stable. The session log holds no recurring warnings from our pieces. The St `parse_shadow_property` warnings are MacTahoe's comma-separated shadows, logged once per theme load. The `mdfx` debug lines are from the debug session at 21:17; debug is off.
- Steam: after the 23:26 restart it fetched ~670 MB (181 MB RaceRoom update + 486 MB Steam Linux Runtime) over the phone tethering, then stalled at 0 Mbps once the PC had no default route. Nothing was changed in Steam.

### Gaming Mode re-tested with all new pieces
`scripts/stage7-retest.sh` (manual gaming/daily, then a 35 s fake game through GameMode): Cinnamon PID unchanged throughout, no crash reports (`reports/gaming-retest-*.txt`). Mac Dock FX stays on while gaming; it is light.

### Bugs found and fixed
| Problem | Fix | Rollback |
|---|---|---|
| After every game, **"Welcome to Blur Cinnamon"** and **"Welcome to Rounded Corners"** notifications popped up: both extensions treat being switched off (by `glass-profile gaming`) as an uninstall and set `new-install=1` | `glass-profile daily` clears `new-install` in the settings of every extension it switched off, before switching them back on. Verified: 1 while gaming → 0 after daily | `backup/stage14a-20261127-004114/glass-profile` |
| Control Center: icon bubbles in the small tiles (Screenshot/Display/Settings) were stretched into wide pills | Bubbles fixed at 30×30 px, centred | `backup/stage14a-20261127-004114/control-center@liquid-glass/` |

Side effect of my own testing: one scripted click landed on the top bar's "Show the desktop" corner button (the pill's icon positions had shifted), which minimized the open windows. A second click on it restored them. One Nemo window ("work_homeworks_other bs") still shows as minimized; it was probably minimized before, so it was left alone.

### Lock screen (cinnamon-screensaver)
The lock screen is a GTK3 app. Its own stylesheet loads at application priority, so `~/.config/gtk-3.0/gtk.css` (user priority) overrides it. Every rule is scoped to `.csstage`, the screensaver's stage class, so no other GTK app changes. Widget positions are fixed in its Python code under `/usr/share/cinnamon-screensaver` (system files): the clock stays left-centre and floats around while idle (burn-in protection). Positions were not changed.

| Change | sudo | Rollback |
|---|---|---|
| `~/.config/gtk-3.0/gtk.css` (from `theme/lockscreen-gtk.css`, there was no gtk.css before): glass pill password field with blue focus ring, round avatar with a light ring, round glass buttons, glass info/media cards with the same light rim, softer error colours | No | `rm ~/.config/gtk-3.0/gtk.css` |
| Fonts: time `Ubuntu 64` → `Inter Display SemiBold 72`, date `Ubuntu 24` → `Inter Display Medium 20`, message `Ubuntu 14` → `Inter Display 14` | No | values in `backup/stage14-20261127-004415/screensaver-settings.txt` |
| Restarted the screensaver daemon so it reads the CSS; checked it answers `cinnamon-screensaver-command -q` | No | — |

Not changeable without editing system files: clock position, wallpaper blur behind the password box, and the LightDM login screen (needs sudo, `/etc/lightdm/slick-greeter.conf`).

Checked by locking the screen (00:45) and tapping Shift to show the unlock box (`screenshots/stage14-lock-awake2.png`): Inter clock, glass-pill password field with blue focus ring, round glass unlock/switch-user/keyboard buttons. **The screen was left locked**; the user unlocks it with their password. Final read-only check before locking: all OK, 0 JS errors, work area 0,36. GPU read 9 % in that 10 s sample (0 % in the 30 s idle sample earlier; a notification was on screen).

## Stage 15: fluid menus and top bar, show-desktop key (2026-11-27 08:15), user request

| Change | sudo | Rollback |
|---|---|---|
| Main menu (Super key) animation `enable-animation` false → true (it opened with no animation at all) | No | `backup/stage15-20261127-081506/0.json` → `~/.config/cinnamon/spices/menu@cinnamon.org/` |
| Mac Dock FX 1.5: **every menu pops out of its button**: `PopupMenu.open` wrapped so a menu Cinnamon animates also scales 0.9 → 1 (240 ms, ease-out-quint) from the edge/point facing the button that opened it, and shrinks to 0.95 while fading out on close. Restored on disable | No | Disable Mac Dock FX, or `backup/stage15-20261127-081506/mac-dock-fx/` |
| Mac Dock FX 1.5: **top bar as fluid as the dock**: each top-bar applet grows to 1.1× on hover (160 ms), settles back (220 ms), dips to 0.9× when pressed and springs back (ease-out-back) | No | same |
| Show desktop: `Super+D` was already bound (`org.cinnamon.desktop.keybindings.wm show-desktop`); no change | — | — |

Checked: menu still opens and closes normally (Super+Space screenshot, 0 JS errors). `Super+D` tested with XTest: 0/1 windows hidden → 1/1 → 0/1.

## Stage 16: measured stutter, smooth Super menu, notification animations (2026-11-27 08:16–08:45)

User: Super menu and moving windows still stutter; Ctrl+Alt+Esc felt weird (it is Cinnamon's restart key, not a shortcut); wants a shortcut that does what the "Show the desktop" button does; notifications should animate (appear, close, open).

**Shortcut:** the "Show the desktop" button (`cornerbar@cinnamon.org`, click action `show_desktop`) calls `global.workspace_manager.toggle_desktop()`, the same call as the `show-desktop` key `Super+D`. So **Super+D is that button**. README now says so and no longer lists Ctrl+Alt+Esc as a shortcut.

**Measurements** (Mac Dock FX debug mode only: `stage after-paint` frame gaps; XTest-driven test windows; reports in `reports/perf-*.txt`). The PC was rebooted at 08:07, so the session started fresh.
- Steady window drag: p95 frame 17.7 ms (60 fps) with all effects, without Blur, and without Rounded Corners alike. Cinnamon ~35 % of one core, GPU ~10 %. Not resource-bound.
- Starting a drag: one ~50 ms frame; opening a window: one ~75 ms frame. Same with or without Blur / Rounded Corners (wobbly/Cinnamon itself).
- **Main menu: opening froze one frame for ~240 ms every time.** Cause: Cinnamon's menu hides all app buttons when it closes and re-shows them all from an idle callback right after opening, i.e. in the middle of the open animation. Popup blur type made no difference (Liquid Glass vs Dual Kawase vs none measured).
- An early "fix" that kept the buttons shown made it worse (~600 ms per open) and was reverted. An early metric also counted idle time before the key press as a stall; corrected.

| Change | sudo | Rollback |
|---|---|---|
| Mac Dock FX 1.8: while the **main menu** opens, idle work it queues starts only 320 ms later (after the pop animation). Measured on warm opens: `open()` ~32 ms, then frames mostly 15–18 ms with a few ~30 ms (first open after a Cinnamon start still has one ~210 ms build frame) | No | `backup/stage16-20261127-084000/mac-dock-fx/` |
| Mac Dock FX 1.8: **notification banners** pop out of the top-right corner (scale 0.9 → 1, soft spring, 380 ms) and **slide out to the right** while fading when they close. Hiding still runs through the prototype chain, because Blur Cinnamon hooks `_hideNotification` to remove its blur backdrop. A first version replaced it outright and left an empty glass box behind; fixed and re-checked (before/shown/after screenshots clean). The notification list (bell) is a popup menu and already uses the menu pop | No | same |
| Debug-only frame/animation logging in Mac Dock FX (`~/.cache/mac-dock-fx-debug`); off | No | — |

Known, not ours: `compiz-windows-effect` logs `this.actor is null` on a few frames when a window is closed while it is still wobbling.

## Stage 17: resizing the main menu was choppy (2026-11-27 08:46–08:57), user report

User: after pressing the Super key, *resizing* the menu (dragging its edge/corner) stutters. (First read as the top bar changing width; a probe showed the top bar keeps 394 px when the menu opens.)

Measured with a scripted corner drag (XTest, 500 Hz pointer like a gaming mouse) and the Mac Dock FX debug frame log. The menu's resize zone is the actor's outer 10 px (actor 209,33 → 900,498), not the visible box.

| Setup | Frame rate while resizing |
|---|---|
| Before (menu with `box-shadow: 0 10px 30px`) | **~4 fps** (each size step ~285 ms) |
| + one size step per frame, off-screen app buttons parked during the drag | ~4 fps (no change) |
| + **no CSS shadow on menus** | **30 fps** steady (33 ms) |
| + no menu blur (test only) | ~40–47 fps |

Cause: St renders CSS `box-shadow` blur on the CPU and re-renders it on every size change. The 30 px menu shadow I added in Stage 13 cost ~250 ms per resize step. Kept the menu blur (glass) at 30 fps.

| Change | sudo | Rollback |
|---|---|---|
| Theme overrides: menus `box-shadow: 0 10px 30px …` → `none` (the light rim defines the edge) | No | re-add the line in `theme/liquidglass-overrides.css` and rebuild the theme |
| Mac Dock FX 1.9: menu resize applies at most one size per frame (`Meta.later_add` BEFORE_REDRAW + `queue_redraw`), and hides app buttons past the first 40 visible during the drag, restoring them exactly afterwards | No | Disable Mac Dock FX, or `backup/stage16-20261127-084000/mac-dock-fx/` |

Side effects of testing, both reverted: one test saved the menu size as 500×425 (restored to the user's 665×425); Blur's popup settings were switched for tests and restored (`popup-blurType` 10, popup effects on).

## Stage 18: menu resize toward 60 fps, and the menu blur that was never on (2026-11-27 08:58–09:12)

User: resize should be as smooth as the wobbly effect. Measured with the 500 Hz corner-drag test plus new debug timings (paint = before-paint → after-paint; layout = size step → before-paint).

**Found a mistake of mine:** since Stage 13 the menus were **not blurred at all**. Popup blur type 10 (Liquid Glass) draws nothing on popup menus in Blur Cinnamon 2.7.1; screenshots show sharp text behind the menu with type 10 and properly blurred content with type 8. Earlier screenshots that I described as "blurred" were the 58 % CSS tint.

| Change | sudo | Rollback |
|---|---|---|
| Blur Cinnamon `popup-blurType` 10 → **8** (Dual Kawase dynamic, radius 22): menus are frosted glass again | No | `backup/blur-before-blurtype-test.json` |
| Mac Dock FX: during a menu resize drag, hide Blur's backdrop actors for that menu (found in `global.overlay_group` by `_blurCinnamonVisibleRect`/clip matching the menu) and **block Blur's two per-menu handlers** (`notify::allocation` re-clip, and `queue-relayout`, which walks the whole menu tree for accent colours on every relayout). On release: unblock, show, `notify('allocation')` so Blur re-clips to the final size. App buttons past the first 12 visible are parked during the drag as before | No | Disable Mac Dock FX |

| Resize test (500 Hz) | Layout | Paint | Frames |
|---|---|---|---|
| Stage 17 state (shadow removed, blur type 10) | ~10.5 ms | ~7.5 ms | 30 fps |
| Popup blur off entirely (test) | ~3.4 ms | ~4.7 ms | ~58–60 fps |
| **Now** (type 8 blur, paused + handlers blocked while dragging) | **~3 ms** | ~8 ms | **~49–55 fps** (median frame 16.9 ms, some 33 ms frames) |

Checked: after releasing the drag the menu is open with its frosted blur back and every app/category restored; menu size kept at 665×425. Not tested on real hardware input (only XTest).

## Stage 19: dock rises from below when revealed (2026-11-28 12:28–12:45), user report

User: when the dock is hidden behind another app and revealed by touching the bottom edge, it only fades in; it should pop up.

Backup: `backup/stage19-dockrise-20261128-122844/dock-extension.js` (the patched dock before this stage). Patched copy: `extensions/centered-cinnamon-dock-patched.js`.

**Cause found while testing:** Cinnamon's own panel auto-hide had come back on for the dock panel (`panels-autohide` was `['1:intel', '2:false']`; Stage 4 set it to `false`, and none of our scripts write it, so it was most likely changed in Panel settings). Cinnamon's native hide clips the panel to 1 px and slides it with its own `y` animation. That fought the dock extension's reveal, and the second reveal in a row was cancelled about 30 ms in.

| Change | sudo | Rollback |
|---|---|---|
| `panels-autohide` → `['1:false', '2:false']` again (the dock extension does the hiding, as designed in Stage 4) | No | `gsettings set org.cinnamon panels-autohide "['1:intel', '2:false']"` |
| Dock patch `liquidGlassPop`: the whole dock (glass pill and icons) starts 57 px below its place and rises with a soft overshoot (`EASE_OUT_BACK`, 420 ms). On hide it sinks (`EASE_IN_QUAD`, 250 ms) while fading. The real `y` is animated, so Blur's backdrop follows. The dock's three "snap y back" handlers wait while it slides (`state.lgRising`) | No | Copy the backup file back and restart Cinnamon |
| New helper `lgRestY(panel)`: the dock's home position comes from the monitor geometry (`panelPosition`), never from the current `y`, which may be mid-slide | No | same |

Test (`scripts/test-dock-rise2.py`, maximized window hides the dock, pointer touches the bottom edge twice): y goes 769 → 744 → 717 → 707 (overshoot) → 712 in about 0.4 s on both reveals. The glass is visible after the rise (`screenshots/dockrise-shown2-crop.png`). No JS errors.

## Stage 20: light and dark glass, Control Center additions, glass Alt+Tab (2026-11-28 12:44–12:50), "Kerjakan semua"

Backup: `backup/stage20-20261128-124419/` (LiquidGlass-Dark theme, Control Center applet, Mac Dock FX, Blur settings, Alt+Tab style). `glass-appearance` also saves the values it changes on its first run in `~/.local/state/glass-appearance/original/`.

| Change | sudo | Rollback |
|---|---|---|
| New theme `~/.themes/LiquidGlass-Light` = MacTahoe-Light + `theme/liquidglass-overrides.css` + `theme/liquidglass-overrides-light.css` (light frosted glass, dark text, readable top bar and dock, light menus, notifications, OSD, tooltips, Alt+Tab, Control Center) | No | Delete the folder |
| New command `~/.local/bin/glass-appearance light\|dark\|toggle\|status`. It switches GTK + window theme (MacTahoe-Light/Dark), shell theme (LiquidGlass-Light/Dark), icons (WhiteSur / WhiteSur-dark), `org.x.apps.portal color-scheme`, and Blur's tint (general tint 14 % → 58 % white for light; popup and tooltip overrides dark → light). It asks Cinnamon to reload Blur's settings over D-Bus (`updateSetting`), with no restart | No | `glass-appearance dark`; or restore `~/.local/state/glass-appearance/original/` |
| Our own colours moved from inline JS into theme classes (`.lg-dock-dot`, `.lg-cc-*`) so both themes can style them. Mac Dock FX 1.10 (dot = `lg-dock-dot`) | No | Backup folder |
| Control Center: new **Microphone** tile (`wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle`; blue = mic live), **Appearance** tile (runs `glass-appearance toggle`; shows Light/Dark), **Wallpaper** button (`cinnamon-settings backgrounds`). Hover now uses the CSS `:hover` state instead of repainting from JS | No | Backup folder |
| Alt+Tab: `alttab-switcher-style` `'icons+thumbnails'` → `'icons'` (macOS-style row of app icons), styled as the same glass with 24 px corners. Workspace switching was already animated, with the workspace OSD | No | `gsettings set org.cinnamon alttab-switcher-style 'icons+thumbnails'` |

Notes:
- Blur's top bar, dock, notifications, Alt+Tab and OSD all use its *general* tint (no per-type override), so light mode changes the general opacity. The first light attempt changed the per-type keys and had no visible effect; the script was corrected, and Blur's settings were checked identical to the backup after switching back to dark.
- Screenshots: `screenshots/stage20-dark-*.png`, `screenshots/stage20b-light-*.png`. Readability was checked over a dark window (Firefox dark UI) and a very bright, busy image (a YouTube thumbnail with yellow text) in both modes. No JS errors.
- The lock screen keeps its own dark glass style in both modes (`~/.config/gtk-3.0/gtk.css`).
- The desktop was left in **dark** mode, as before.

## Stage 21: final checks, inventory, rollback test (2026-11-28 12:48–12:52)

No settings changed (the rollback test puts everything back). New: `INVENTORY.md`, `scripts/stage21-final.sh`, and more checks in `scripts/phase6-verify.sh`: light theme, `glass-appearance`, native panel auto-hide off, apps present, a single notification daemon. Report: `reports/stage21-final.txt`.

| Check | Result |
|---|---|
| Health check (`phase6-verify.sh`) | All OK. GPU idle 0 %, VRAM 400 MiB, one notification daemon (Cinnamon), Stage 0 backup checksums verify |
| Apps launch | LocalSend, Nuclear and OpenCode Desktop each opened a window; closed again by the test. OpenCode CLI answers `v2.4.2` |
| Refresh rate | 1366×768 @ 59.86 Hz, the monitor's only mode |
| Rollback test | Original Stage 0 look applied (WhiteSur-Dark / Mint-Y-Dark-Aqua / Mint-Y / Pebble-Slate / Yaru, buttons on the right), screenshot, then Liquid Glass restored: every value back exactly (`screenshots/stage21-rollback-pair.png`) |
| Reboot | Tested earlier: the PC rebooted on 2026-11-27 08:07 and the whole setup came up by itself |

Still open, by choice or blocked: RaceRoom test (75 GB update over phone tethering), Heroic (only if you own Epic/GOG games), MangoHud (needs `sudo apt`). See `INVENTORY.md`.

## Stage 22: StandBy clock and real sleep (2026-11-28 13:30–13:40), user request

User: "Sleep" on this PC only made the screen black, unlike Windows sleep. Wanted real sleep, plus a "glorified clock" mode with custom faces. Chosen: 15 min idle → clock, 60 min idle → real sleep.

**Found:** the journal had no suspend at all, ever. What looked like sleep was Cinnamon's 15-minute lock screen and the screen turning off at 30 minutes. Real sleep works on this machine: `CanSuspend` = yes, deep S3 is supported, and the USB keyboard is allowed to wake it.

Backup: `backup/stage22-20261128-133512/` (Control Center applet, the three changed settings).

| Change | sudo | Rollback |
|---|---|---|
| New `~/.local/bin/glass-standby` (GTK + WebKit) with page `~/.local/share/glass-standby/standby.html` (source `standby/`). Full-screen clock with four faces: **Liquid Glass** (time on a glass slab over the wallpaper), **Analog** (sunburst dial, sweeping second hand driven by CSS, no per-frame JS), **Bold** (huge two-colour digits), **Aurora** (slow colour fields). Arrows or scroll change the face (remembered); any other key, a click or moving the mouse leaves. Dims at night (23:00–06:00). Menu entry "StandBy" | No | Delete the two files and `~/.local/share/applications/glass-standby.desktop` |
| New `~/.local/bin/glass-idle`, started with the session (`~/.config/autostart/glass-idle.desktop`). At 15 min idle it opens StandBy; leaving it then shows the lock screen. At 60 min it runs `systemctl suspend`, and Cinnamon locks on suspend. It skips both while an app blocks idle (video, game), a fullscreen window is focused, or Gaming Mode is on. It skips sleep while an app blocks sleep or more than ~1 MB/s is downloading (Steam updates). Times: `~/.config/glass-standby/config.json` (`standby_min`, `sleep_min`, 0 = never). Log: `~/.cache/glass-idle.log` | No | Delete the autostart file and `pkill -f glass-idle` |
| `org.cinnamon.desktop.screensaver idle-activation-enabled` true → **false** (StandBy replaces Cinnamon's own 15-minute lock; the lock comes when you leave StandBy) | No | `gsettings set org.cinnamon.desktop.screensaver idle-activation-enabled true` |
| `sleep-display-ac` 1800 → **5400** (screen-off only as a safety net if the PC could not sleep) | No | `gsettings set org.cinnamon.settings-daemon.plugins.power sleep-display-ac 1800` |
| Control Center: **StandBy** and **Sleep** buttons | No | Backup folder |

Tests: all four faces render (`screenshots/stage22-faces.png`). Bold face: the last digit was clipped at the right (gradient text is painted only inside its box), fixed with padding; colon spacing widened. A test copy of the idle timer (18 s, no lock, no sleep) opened StandBy by itself. The real timer is running. **Not tested by me:** an actual sleep and wake, because that needs someone to press a key. Use the Sleep button once to check that the screen comes back.

### Stage 22d: transition from StandBy to the lock screen (2026-11-28 14:15–14:25), user request

Before: leaving StandBy that the idle timer had opened made the lock screen pop up instantly (cinnamon-screensaver shows its stage at full opacity, with no fade).

| Change | sudo | Rollback |
|---|---|---|
| `standby.html`: when leaving a StandBy opened by the idle timer, the clock face blurs and fades into the wallpaper (the lock screen's own background). The time starts exactly on top of the face's digits and glides in 0.8 s to the place, font and size of the lock-screen clock (Inter Display SemiBold, left edge x=95, digits y=329–374, measured from a real lock screenshot). Only then does the real lock screen appear over the identical picture. StandBy opened by hand fades out quickly instead of vanishing | No | `backup/standby-before-stage22d.html` |
| `glass-standby`: after the lock screen is up, it nudges the pointer by 1 px so the password field shows at once (one key press from clock to password, not two), then closes underneath | No | `backup/glass-standby-before-stage22d` |

Test (`scripts/test-standby-morph.sh`, records the transition with ffmpeg, no real lock): no double clock at any frame. Final clock ink box (95, 330)–(327, 375) vs lock screen (95, 329)–(357, 374); the widths differ only because the times differ. Then moved up 1 px. The real lock hand-off was not run by me, because it needs your password: run `glass-standby --idle` and press a key to see the whole sequence.

### Stage 22e: smoother hand-off to the password field, glass widget faces (2026-11-28 14:35–14:45), user request

User: the step into the password field was a bit choppy; wanted more glass widgets.

**Cause of the choppiness:** the real lock screen first appeared without the password field. The field popped in instantly (cinnamon-screensaver just calls `show()`) when a pointer nudge arrived 120 ms later. In addition, the page blurred the whole screen (`filter: blur`) during the transition, which is expensive.

| Change | sudo | Rollback |
|---|---|---|
| The page fades in an exact copy of the lock screen's name, password field, buttons and ⌘ button. Measured against a real lock screenshot: every element is within 1 px. When the real lock screen covers it, nothing visibly changes | No | `backup/standby-before-stage22d.html` |
| `glass-standby` nudges the pointer every 40 ms from the moment it asks for the lock until a few nudges after the lock is up, so the real password field shows in its first frames | No | `backup/glass-standby-before-stage22d` |
| Transition without the full-screen blur (fade and scale only); WebKit hardware acceleration forced on | No | same |
| New face **Widgets**: four glass cards. Clock; Calendar (month grid, today marked); Now Playing (any MPRIS player such as Nuclear or Firefox: cover art, title, artist, playing/paused with a small equaliser); System (CPU %, RAM %, GPU °C rings). Data is pushed from `glass-standby` every 2 s, read locally from D-Bus and `/proc`/`/sys` | No | same |
| New face **Glass Dial**: an analog clock cut from glass plus a glass date card, over the wallpaper. Faces now: Liquid Glass, Widgets, Glass Dial, Analog, Bold, Aurora | No | same |

Tests: all six faces on screen (`screenshots/stage22e-faces.png`; Widgets showed the paused YouTube video, CPU 10 %, RAM 42 %, GPU 60 °C). Transition recorded (`screenshots/stage22d-morph-strip.png`). Copy vs real lock screen: field (486,346)–(787,389) vs (485,345)–(788,390), name and buttons identical, clock ink box identical in height and position. The real lock hand-off still needs your password to see; `glass-standby --idle`.

## Stage 23: Suspend did nothing, because of a broken disk (2026-11-28 14:50–14:56), user report

User: pressing Suspend in the power dialog did not work.

**Cause:** the kernel log showed each suspend starting ("PM: suspend entry (deep)") and then being cancelled: `sd 1:0:0:0: [sda] Synchronize Cache(10) failed … Aborted Command`, `scsi_bus_suspend returns -5`, "Some devices failed to suspend". `sda` is a **Seagate ST9500325AS 500 GB** laptop disk on SATA port 2. Since boot it has reported **0 sectors** ("failed to read native max address", no partitions, nothing readable), so it is most likely broken or badly connected. The Toshiba 1 TB game/data drive (`sdd`) and the NVMe system disk were not involved.

| Change | sudo | Rollback |
|---|---|---|
| `/etc/udev/rules.d/90-liquid-glass-ignore-dead-disk.rules`: remove the disk with model `ST9500325AS*` from the system as soon as it appears (also on every boot). Run by the user (`scripts/fix-dead-disk-suspend.sh`, sudo typed by the user) | **Yes** | `sudo rm /etc/udev/rules.d/90-liquid-glass-ignore-dead-disk.rules`, reboot |
| Removed it from the running system (`echo 1 > …/1:0:0:0/device/delete`) | **Yes** | Reboot (with the rule removed) |

Test: `rtcwake -m mem -s 20`. Suspend entry 14:54:15, resume 14:54:30, "PM: suspend exit" with no device errors. After wake-up: Wi-Fi reconnected, Cinnamon and `glass-idle` running. The kernel logged the usual AMD GPU "PCI CONFIG reset" and an xHCI USB re-init on resume, both normal for this hardware. Report: `reports/fix-dead-disk-suspend.txt`.

Hardware advice for the user: if the Seagate disk is not needed, unplug it while the PC is off. If it holds data that matters, check its SATA and power cables first.

Also found: the Claude desktop app holds a session "suspend" inhibitor (`flags=4`, reason "Electron") while it is open. `glass-idle` respects such inhibitors, so its automatic 1-hour sleep does not happen while Claude is open. Manual Suspend/Sleep is not affected.

Naming: Cinnamon's power dialog calls it **Suspend**; it is the same as Windows **Sleep** (suspend to RAM, S3 "deep").

### Stage 23b: automatic sleep ignores the Claude desktop app's blocker (2026-11-28 15:00), user choice

| Change | sudo | Rollback |
|---|---|---|
| `glass-idle` now lists the session's inhibitors itself and skips those from apps in `ignore_inhibitors` (in `~/.config/glass-standby/config.json`; default and current value: `["claude-desktop"]`). Every other blocker (video players, games, downloads, fullscreen, Gaming Mode) still stops StandBy and sleep. A failed sleep request is now logged in `~/.cache/glass-idle.log` | No | Set `"ignore_inhibitors": []`, or copy `backup/glass-idle-before-stage23b` to `~/.local/bin/glass-idle` |

Test (`scripts/test-idle-inhibit.py`, live): with the list, nothing blocks sleep; without it, the blocker is `/usr/lib/claude-desktop/claude-desktop`. Timer restarted with the new version.

## Stage 24: StandBy in the power dialog, "Suspend" shown as "Sleep" (2026-11-28 15:05–15:10), user request

User: the power dialog only has Shut Down / Suspend / Restart / Cancel. Where is the clock display, and where is sleep?

| Change | sudo | Rollback |
|---|---|---|
| Mac Dock FX 1.11 wraps `EndSessionDialog.prototype._getCapabilities` (Cinnamon's power dialog) at runtime; no system file is edited. In Shut Down mode it renames "Suspend" to **Sleep** (the same action: suspend to RAM) and adds a **StandBy** button before it. StandBy closes the dialog the normal way (Cancel) and starts `glass-standby --idle`, so leaving the clock shows the lock screen with the transition. Restored on disable | No | Disable Mac Dock FX, or `backup/mac-dock-fx-extension-before-stage24.js` |

Note: the module's `DialogMode` is a `const`, so it is not visible from outside. The first try failed on it (`mod.DialogMode is undefined`, logged, dialog unaffected); the code now uses the value 1 (SHUTDOWN).

Tests (`scripts/test-power-dialog.sh`, `scripts/test-power-standby-click.sh`): the dialog shows Cancel · StandBy · Sleep · Restart · Shut Down (`screenshots/stage24-power-dialog.png`). Escape still cancels. Clicking StandBy opened the clock (closed by the test without locking).

## Stage 25: GPU fan near full speed after waking from sleep (2026-11-28 15:12–15:18), user report

User: after Sleep and waking to the password field, the fan suddenly runs at full speed.

**Cause:** the RX 580 fan. After wake-up its control was still "automatic" (`pwm1_enable=2`), yet it ran at 2939 of 3300 RPM at only 51 °C. This is a known amdgpu bug on Polaris cards: automatic fan control is not re-armed after resume. The CPU fan is driven by the motherboard and has no sensor driver on Linux here, so it cannot be read.

| Change | sudo | Rollback |
|---|---|---|
| `/usr/lib/systemd/system-sleep/liquid-glass-gpu-fan` (source `scripts/liquid-glass-gpu-fan.sleep-hook`): after every resume it switches the GPU fan to manual for 0.5 s, then back to automatic, and logs `liquid-glass-gpu-fan` in the journal. It runs inline (about 1.5 s), because systemd ends background children when the sleep service finishes | **Yes** (typed by the user) | `sudo rm /usr/lib/systemd/system-sleep/liquid-glass-gpu-fan` |
| Re-armed once by hand right away | **Yes** | – |

Results (`reports/fix-gpu-fan.txt`, `reports/fan-hook-check.txt`):
- Manual re-arm: 2939 → 1356 RPM within 3 s.
- A real Sleep through systemd at 15:16:49 woke at 15:16:54; the hook ran at 15:16:55 and the fan was 1365 RPM, automatic, 48 °C.
- Note: `rtcwake` suspends the kernel directly and skips systemd's hooks. Use the normal Sleep button to test the hook.

## Stage 26: less RAM at idle (2026-11-28 15:18–15:35), user request ("max 2.5–3 GB idle, system files allowed")

Measured first (`scripts/ram-audit.sh`, `scripts/ram-audit2.sh`; reports `ram-audit-before.txt`, `ram-audit2.txt`). With Firefox (YouTube) and Claude open, 6.65 GB was used:

| Part | RAM |
|---|---|
| Firefox | 2.26 GB |
| Claude desktop + Claude Code | 2.18 GB |
| Desktop session (Cinnamon 179 MB, nemo-desktop, trays, daemons) | 0.84 GB |
| System services (Xorg 127 MB, fwupd, ollama, NetworkManager, …; RSS) | 0.50 GB |
| Kernel (unreclaimable slab) | 0.39 GB |

The desktop itself was already under the target; the apps make up the rest. Trimmed what this PC does not use (`scripts/stage26-ram-trim.sh`, sudo typed by the user; backup `backup/stage26-20261128-152305/`):

| Change | sudo | Rollback |
|---|---|---|
| Disabled `cups-browsed` (network printer discovery), `touchegg` (touchpad gestures; no touchpad), `ModemManager` (mobile modems; USB tethering does not use it), `kerneloops` | **Yes** | `scripts/stage26-ram-trim-rollback.sh` |
| `cups` print server: no longer always running, started on demand by `cups.socket`/`cups.path`. **Note:** on Ubuntu, disabling `cups.service` also disabled the socket/path units; the script now re-enables them afterwards, and the fix was applied with a separate sudo command | **Yes** | same |
| Session autostarts off (user level, `~/.config/autostart/*.desktop` with `Hidden=true`): blueman (no Bluetooth hardware), mintreport tray, Evolution calendar alarms, printer tray, Warpinator autostart, Sticky Notes autostart. User service `obex` (Bluetooth file transfer) masked | No | same |

After (`reports/ram-audit-after.txt`, same apps open): system 457 MB, desktop 744 MB (now including the widgets of Stage 27), total used 6.44 GB. **Desktop at idle ≈ 1.9 GB** (used minus Firefox and Claude). Not touched (the user's own tools): Ollama service (33 MB idle), Update Manager tray, fwupd, input method (ibus).

## Stage 27: Glass Widgets on the desktop (2026-11-28 15:25–15:35), user request

| Change | sudo | Rollback |
|---|---|---|
| New desklet `~/.local/share/cinnamon/desklets/glass-widgets@liquid-glass` (source `desklets/`). One desklet with four instances, top right of the desktop: **Clock**, **Calendar** (today marked), **System** (CPU %, RAM used, GPU and CPU °C, colour bars), **Now playing** (any MPRIS player, cover art, ⏮ ⏯ ⏭ controls). It runs inside Cinnamon: no extra process and no web engine. Clock and calendar follow Cinnamon's wall clock (once a minute); system and music poll every 3 s at low priority. Right-click a widget → Configure to change its kind | No | `gsettings set org.cinnamon enabled-desklets "[]"`, delete the folder |
| Theme classes `.lg-widget*` in both overrides (dark glass / light glass), so the widgets follow `glass-appearance` | No | `backup/stage27-*/` |

Cinnamon memory: 247 MB before, 242 MB after the restart with the four widgets, so no measurable cost. The glass is Blur Cinnamon's real effect: all four instances are in its `desklets-list` (enabled) and use the general settings, the same Liquid Glass (type 10) as the top bar and dock. The corner radius is taken from the widget (24 px). Shown over a busy wallpaper, which was then restored (`screenshots/stage27-glass-busy.png`). Fixed during testing: the month name was cut ("NOVEMB…"); bar fills started in the middle (a BinLayout ignores the child alignment, now a BoxLayout); media icons were too small; gaps evened out from measured heights (clock 111, calendar 196, system 168 px).

## Stage 28: lock-screen cover, menu logo, Tahoe-style widgets, ziuus-style glass, Widgets editor (2026-11-28 17:20–17:45), user requests

Reviewed first (read only; nothing from them was run):
- **Sarthak-Cyb3r/macos-tahoe-linux-mint** (MIT). Its widgets are a Cinnamon desklet: dark cards (rgba 24,26,34 at 0.78), 22 px corners, a shadow, bold 38 px clock, blue uppercase date, Activity rows. There is no blur, and the weather is static text. Its installer uses `curl | sh`, LD_PRELOAD and sudo theme copies, so only the visual style was borrowed.
- **ziuus/liquid-glass** (MIT). A Rust/wgpu engine for Wayland, so it cannot run on Cinnamon/X11. Its shader recipe (curved edge bevel that refracts strongly, 7-tap chromatic dispersion, specular glint, contact shadow) maps onto Blur Cinnamon's Liquid Glass parameters.

| Change | sudo | Rollback |
|---|---|---|
| Lock screen: the round-avatar style (`.framedimage`, radius 9999 px with a ring) also hit the **media cover / video thumbnail**, turning 16:9 YouTube thumbnails into an odd pill. It is now scoped to `.unlockbox .framedimage`, and the cover (`.albumart .framedimage`) gets its own glass frame (22 px radius, 10 px padding, light rim, shadow; GTK does not clip images, so the padding keeps the corners inside) | No | `backup/lockscreen-gtk-before-stage28.css` → `~/.config/gtk-3.0/gtk.css` |
| Menu logo: the 3×3 grid (`view-app-grid-symbolic`) replaced by our own symbolic glass-drop icon `liquid-glass-logo-symbolic` (follows light/dark). The Apple logo was not used (trademark) | No | `backup/stage28-*/menu-0.json` |
| Widgets restyled after Sarthak's cards: blue uppercase date, bold 34 pt clock with tight tracking, 22 px corners, shadow, lighter tint (0.24) so the glass shows; System got a **Disk** bar (free space on /) | No | `backup/stage28-*/desklet`, theme backups |
| New `~/.local/bin/glass-preset classic\|ziuus\|original\|status` (source `scripts/glass-preset`) switches Blur's Liquid Glass parameters live. **ziuus** (now active): strength 0.92, bezel 26, rim 4.2, thickness 2.2, glare 0.5, inner shadow 0.3, **chromatic dispersion 0.18** (was 0). ziuus's literal values (bevel 16, strength 0.78, dispersion 0.12) were tried first and changed about 1 % of the dock's pixels, so they were turned up until the edge refraction and colour split were visible over a sharp wallpaper (`screenshots/stage28-city-cmp.png`: classic / first try / strong) | No | `glass-preset classic` (the previous look) |
| New app **Widgets** (`~/.local/bin/glass-widgets-editor` + `~/.local/share/glass-widgets/editor.html`, source `apps/glass-widgets-editor/`). Like Downloader: own icon, menu entry, pinned on the dock. It shows a scaled screen preview (wallpaper, top-bar and dock areas, real widget sizes read from Cinnamon with `org.Cinnamon.Eval`). Drag with an 8 px snap, add Clock/Calendar/System/Now Playing, remove, arrange (right column / left column / two columns), Save → `enabled-desklets` updated live; other desklets untouched | No | Remove the files and the pin (`backup/stage28b-*/` has the window-list settings) |
| Glass Widgets 1.1: no dragging on the desktop any more (`_draggable.inhibit`); right-click → **Edit widgets…** opens the app | No | `backup/stage28-*/desklet` |

Tests:
- Save logic tested without the mouse (`scripts/test-widgets-editor-logic.py`): two columns plus a new widget written correctly (new id 5, kind clock), then the original layout restored exactly. PASS.
- Page logic (arrange, add, drag, save payload) tested in an isolated browser pane.

**Incident:** the first on-screen click test (`test-widgets-editor.sh`) assumed the editor window was in front. It was not: the clicks landed in the Claude app's sidebar and switched its view to another conversation. Nothing was typed or sent. The script now raises the editor and checks `_NET_ACTIVE_WINDOW` before every click, and aborts otherwise (it did abort on its second run). On-screen click tests are no longer used for this app.

Not verified by me: the lock-screen cover frame (needs a locked screen while media plays; your password).

### Stage 28c: no blue outline while dragging widgets (2026-11-28 17:50), user request

| Change | sudo | Rollback |
|---|---|---|
| Theme: Cinnamon's desklet drag placeholder (MacTahoe: 2 px `#0088FF` border with a blue fill) is now a faint glass ghost (1 px white rim at 0.18, 22 px corners, 6 % fill; dark text variant in Light). Theme reloaded live with `Main.loadTheme()` | No | `backup/LiquidGlass-*-before-stage28c.css` |
| Widgets app: no outline while a widget is dragged (only a slight lift and shadow); the selected widget shows a thin white ring instead of a blue one | No | edit `apps/glass-widgets-editor/editor.html` |

## Claude app autostart off (2026-11-28 ~18:50), user request

Audit (`reports/ram-audit.txt`, 3 min after boot): 2.48 GB used, of which the Claude desktop app (started at login) was ~1.4 GB PSS. Without it, desktop plus all Liquid Glass features ≈ 1.1 GB.

| Change | sudo | Rollback |
|---|---|---|
| `~/.config/autostart/claude-desktop.desktop`: `X-GNOME-Autostart-enabled=true` → `false` | No | `cp -p backup/claude-autostart-20261128/claude-desktop.desktop ~/.config/autostart/` |

## Stage 29: menu logo "Big Brother is watching you" (2026-11-28 19:02), user request

The user did not like the glass drop and picked an eye after Orwell's *1984* from six 1984-themed drafts (eye, telescreen, pixel "84", pixel computer, hammer, pixel cursor). Script: `scripts/stage29-menu-logo-eye.sh`.

| Change | sudo | Rollback |
|---|---|---|
| New symbolic icon `liquid-glass-eye-symbolic` (source `theme/icons/liquid-glass-eye-symbolic.svg`: almond, iris ring, pupil; one fill with even-odd cut-outs, so it follows light/dark) installed to `~/.local/share/icons/hicolor/scalable/apps/`, icon cache refreshed | No | Delete the file; the old drop icon is still installed |
| Menu `menu-icon`: `liquid-glass-logo-symbolic` → `liquid-glass-eye-symbolic`. Editing the settings file alone did not change the top bar; the menu applet was reloaded with `org.Cinnamon.ReloadXlet menu@cinnamon.org APPLET` (no Cinnamon restart) | No | `cp backup/stage29-20261128-190201/menu-0.json ~/.config/cinnamon/spices/menu@cinnamon.org/0.json`, then the same ReloadXlet call |

Checked: `screenshots/stage29-topbar.png` shows the eye left of the clock in the top-bar pill.

## Stage 30: Magic Lamp minimize (macOS genie) (2026-11-28 21:42), user request

Reviewed first: **klangman/CinnamonMagicLamp** (GPL-3.0, commit `886a883`, 2024-12-01; clone in `downloads/magic-lamp/src`, checksums in `downloads/magic-lamp/SHA256SUMS`). 531 + 113 lines of JS. No spawn, no network, no file writes. It replaces `Main.wm._shouldAnimate` through a small chain manager so Cinnamon skips its own minimize/unminimize animation, then deforms a clone of the window (Clutter.DeformEffect) toward the window's icon geometry, which the dock's grouped window list sets. Metadata says Cinnamon 5.6, which Cinnamon's version check accepts on 6.6. None of our extensions hook `_shouldAnimate` or the minimize signals for animation (Blur Cinnamon only listens to them for panel transparency). Known upstream limit: windows that cannot be cloned (Steam) may animate as a black shape.

| Change | sudo | Rollback |
|---|---|---|
| `CinnamonMagicLamp@klangman` installed to `~/.local/share/cinnamon/extensions/` and added to `enabled-extensions` (`scripts/stage30-magic-lamp.sh`) | No | `bash scripts/stage30-magic-lamp.sh --rollback` (Cinnamon's own minimize effect comes back) |

### Stage 30b: genie tuned (21:46), user: "the balloon effect needs tuning"

| Change | sudo | Rollback |
|---|---|---|
| Code patch, source `extensions/magic-lamp-patched.js` (2 changes vs upstream): the timeline is eased (`EASE_IN_OUT_SINE`, was linear) and the bend phase is 42 % of the time (was 30 %) | No | `bash scripts/stage30b-magic-lamp-tune.sh --rollback backup/stage30b-20261128-214629` |
| Settings: duration 350 → **520 ms**, x-tiles 20 → 12, y-tiles 20 → 48 (the curve toward a bottom dock is computed along y) | No | same |

Checked: slow-motion capture (`scripts/capture-magic-lamp.sh`, 3.2 s duration on a test calculator only): `screenshots/lamp-after-grid.png` shows the bottom of the window narrowing and curving into the calculator's dock icon, then sliding in. The first capture (`lamp-before-grid.png`) missed the animation because a settings change is only read after the extension reloads; the script now reloads it. Effect actors seen on both minimize and unminimize (`reports/test-stage30-31b.txt`), no JS errors.

### Stage 30c: genie into the icon, jelly jiggle, dock peeks up (21:56–22:00), user: "raise it a little, tune the balloon more like the Mac, mix it with the jiggle effect"

Source changes in `extensions/magic-lamp-patched.js` and `extensions/centered-cinnamon-dock-patched.js`; installer `scripts/stage30c-genie-jiggle-dock-peek.sh`.

| Change | sudo | Rollback |
|---|---|---|
| Magic Lamp: the genie aims at the **middle of the dock** and ends 62 % as wide as the app's button, instead of running into the screen's bottom edge | No | `bash scripts/stage30c-genie-jiggle-dock-peek.sh --rollback backup/stage30c-20261128-215638` |
| Magic Lamp: the button position comes from the dock's window list (untransformed walk up to the panel). While the dock is hidden it is scaled to nothing and reports every window's icon as a zero-size point (`379,712,0,0`, `scripts/probe-icon-geometry.sh`), which sent the **restore** genie out of the top of the screen | No | same |
| Magic Lamp: **jelly jiggle**. Minimize: one decaying wobble in the first 28 % while the window is "grabbed". Restore: after the genie lands, a 430 ms settle (2.4 decaying wobbles). The side away from the dock moves most; it stretches while it narrows, with a little sway. Amplitude 5 % of the window size (`LG_JIGGLE`). Easing is now done in code (sine in-out) because the restore timeline also carries the settle | No | same |
| Dock: on every minimize the hidden dock **peeks up** (its usual spring rise) and stays for 1.15 s, then hides as usual. Skipped in edit mode, over a fullscreen window, and in the gaming profile. The rise is started on idle: started in the same signal, it re-laid the dock out before Magic Lamp had read the button and the genie went to the bottom-left | No | same |

Checked with slow-motion captures (`scripts/capture-magic-lamp2.sh`, 2.6 s, maximized test calculator only): `screenshots/lamp2-e-min-grid.png` shows the dock rising, the jiggle, and the window funnelling into the calculator button at the right end of the dock; `lamp2-e-res-grid.png` shows it coming out of that button, then the settle wobble. Earlier attempts kept for comparison: `lamp2-c-*` (restore came from the top), `lamp2-d-*` (minimize went to the bottom-left). No JS errors.

## Stage 32: one motion system for the five window animations (2026-11-28 22:27–22:40), user brief

The user gave a written brief: minimize, restore, maximize, unmaximize, open and close should be smooth, physically coherent, without bounce or content distortion, and the cause should be found in the implementation, not by changing durations. Installer `scripts/stage32-motion.sh`. Backup of the state before this stage: **`backup/stage32-20261128-222728/`** (a second run made `stage32-20261128-223218`, which already contains the first version).

### What was found

| Finding | Evidence |
|---|---|
| Cinnamon 6.6.9 animates open, close and size changes with 120 ms `EASE_OUT_QUAD` tweens, and a size change by **scaling** the new window from the old size: contents stretch whenever the aspect ratio changes | `/usr/share/cinnamon/js/ui/windowManager.js` lines 298–304, 785–811, 951–959, 1098–1105 |
| **Open:** after a new window maps, the main loop is busy for ~150 ms (dock, Rounded Corners, Blur and others set the window up), no frame is drawn, and a wall-clock animation was already at 99.7 % at the first frame. The window popped in; Cinnamon's own 120 ms animation has the same problem | `reports/probe-genie-cost.txt` (actor sampled every 50 ms) |
| **Minimize/restore** ran at ~33 fps (median frame interval 30.6 / 25.7 ms). Cinnamon's own minimize measured just as badly (25.8 / 38.5 ms), so the genie grid was not the cause. Frame budget: paint 12 ms vs 5 ms for maximize, plus 15–18 ms of main-loop work between frames | `reports/probe-genie-cost.txt`, `reports/probe-frame-budget.txt` |
| Magic Lamp redraws the **whole window group** every frame (`this.actor.get_parent().queue_redraw()`) and uses a wall-clock timeline that loses its first frames to the same main-loop stall | upstream `extension.js` |
| **Compiz Windows Effect** has maximize/unmaximize/tile wobble handlers, but they are not connected here: preset Custom with `maxUnmaxFactor` 0. It only wobbles window moves (not one of the five categories). No conflict; left as is | its `extension.js` lines 246–253, settings |
| **Blur Cinnamon** wraps `Main.wm._sizeChangeWindowDone` to re-sync its window-blur clips; any replacement must call through `Main.wm` | its `extension.js` lines 428, 6642, 6673 |
| **Rounded Corners** clips the window's *surface* child, not the window actor: no conflict with a clip on the actor | its `_setClip()` |
| **Mac Dock FX** has no window-lifecycle hooks. **Centered dock** only has our minimize peek (Stage 30c), whose spring rise (420 ms, overshoot) arrived after a 340 ms minimize | grep of all four extensions |
| **Burn My Windows** (klangman, commit `04de3af`, clone in `downloads/burn-my-windows/src`, not installed): requires Cinnamon 6.2+, so it would run on 6.6.9; its Magic Lamp effect is the same algorithm as the installed extension (same linear timeline); it has no maximize animation; its README says window shadows are not part of the animation and pop in/out. **Not a better replacement**; migration not proposed | its README and `effects/MagicLamp.js` |
| Unmaximize returns the calculator to 470×504 instead of 560×560 | **App behaviour**, not the animation: identical with Cinnamon's own handlers (A/B in `reports/test-geometry-ab.txt`); position is restored exactly |

### What changed

| Change | sudo | Rollback |
|---|---|---|
| New extension **Glass Motion** (`extensions/glass-motion@liquid-glass/`). Blocks Cinnamon's own `map`, `destroy` and `size-changed` handlers on `global.window_manager` (ids 1963/1964/1962, the first handlers, connected in WindowManager's constructor; confirmed consecutive with its other handlers) and connects its own. All bookkeeping (dimming, sounds, `_mapping/_destroying/_resizing`, `*Done()` finishers used by `kill-window-effects`) is Cinnamon's code, called as is; on any exception the window is completed the Cinnamon way. Disable unblocks the handlers (verified: ids `null` after disable, same ids after re-enable) | No | `bash scripts/stage32-motion.sh --rollback backup/stage32-20261128-222728` |
| Motion tokens (cubic-bezier, verified monotonic with no overshoot): geometry `(0.2, 0, 0, 1)` 270 ms; open `(0.05, 0.7, 0.1, 1)` 220 ms, scale 0.94 → 1, opacity faster (150 ms); close `(0.3, 0, 0.8, 0.15)` 180 ms, scale 1 → 0.95, fade reaches 0 exactly at the end; dialogs scale 0.97. Cinnamon's slow/normal/fast setting still multiplies them | No | same |
| **Maximize/unmaximize/tile: no stretching.** The window's visible rectangle morphs from the old frame to the new one: the new contents move with the rectangle's corner and are clipped to its size (like a fast live resize), Cinnamon's clone of the old contents rides on top, clipped the same way, and fades out in the first 40 %. Client-side shadow margins are read every frame (the app sends its new buffer mid-animation). No morph while a window is being dragged (follows the pointer) | No | same |
| **Clock starts at the first delivered frame** (Glass Motion and Magic Lamp): the timeline is only a ticker, progress = time since the first frame. Open now plays fully after the setup stall | No | same |
| **Magic Lamp patch:** jiggle off (`LG_JIGGLE` 0, `LG_SETTLE` 0; the brief asks for no bounce), symmetric `cubic-bezier(0.42, 0, 0.58, 1)` so a restore is the exact time-reverse of a minimize, the window fades over the last 45 % of a minimize / first 45 % of a restore, redraws only its own clone instead of the whole window group, ends by its own clock; 340 ms, grid 8×24 (was 12×48: 225 instead of 637 per-vertex JS calls a frame). Also fixed an upstream use-after-destroy when the overview opens mid-animation | No | same |
| **Dock patch:** the rise that receives a minimizing window is 200 ms `EASE_OUT_CUBIC` with no overshoot (normal reveals keep the spring) | No | same |
| A first version stopped a running morph on every repeated `size-changed`. Muffin emits several per maximize, so every morph ended after one frame (`reports/probe-size-change.txt`, `probe-morph.txt`). Fixed to Cinnamon's behaviour (ignore while running) before the final tests | — | — |

### Measured (59.86 Hz screen, so 16.7 ms is perfect; `reports/test-stage32.txt` and earlier runs)

| Animation | Before (median / p95 ms) | After (median / p95 ms) |
|---|---|---|
| Minimize | 30.6 / 44.3 | 17.0–22.9 / 39–40 |
| Restore | 25.7 / 45.0 | 17.5–19.3 / 27 |
| Maximize | 17.8 / 26.9 (but stretched contents) | 16.8–17.6 / 20–40 (no stretching) |
| Unmaximize | 16.7 / 45.8 | 18.1–19.8 / 33–35 |
| Close | 24.9 / 87.9 | 16.8–17.5 / 26–48 |
| Open | popped in (animation finished before the first frame) | plays fully after the setup stall |

After every animation the window was checked: no clip, translation 0, scale 1, opacity 255, all of Cinnamon's bookkeeping sets empty, maximized frame = work area. Slow-motion captures (×8, test hook `Main.wm.__lgMotionSlow`): `screenshots/motion32-{max,unmax,open,close}-grid.png`.

Not solved: the genie still varies between 17 and 23 ms a frame depending on load (a video was playing in the browser during every test). The remaining cost is outside the animation code: Blur Cinnamon recomputing the dock's glass while the window passes under it, and the window list reacting to the state change. Not tested by me: dragging a maximized window off the top (the morph is skipped by design) and multi-monitor.

### Stage 32b: top bar and dock pills restored (22:44), user: "why did you change the top bar and dock"

**My mistake, not a design change.** During the Stage 32 install the centered dock extension was loaded twice within 5 ms (`~/.xsession-errors` 22:27:28.749 and .754): `stage32-motion.sh` reloaded it with ReloadXlet and right after changed `enabled-extensions` to add Glass Motion. The second `enable()` ran on top of the first, so the extension lost track of its panels: the top bar and the dock became Cinnamon's plain full-width bars, the dock no longer hid over maximized windows and reserved 50 px (work area 0,36,1366,**682** instead of 732). Its next `disable()` failed with `TypeError: getModuleByIndex(...) is undefined`. Every screenshot from 22:27 on (`motion32-*`) shows the full-width bars; `lamp2-e-*` (21:59) still shows the pills.

| Change | sudo | Rollback |
|---|---|---|
| One clean disable → enable of `centered-cinnamon-dock@mostlynick3` (`scripts/fix-dock-double-load.sh`). No setting changed. Checked (`reports/probe-panels.txt`, `screenshots/panels-now-edges.png`): top bar pill 400 px wide at x 483 with 14 px corners, dock pill 608 px with 18 px corners, dock hidden over the maximized window, work area back to 0,36,1366,732 | No | — |
| `scripts/stage32-motion.sh` (install and rollback) no longer uses ReloadXlet: each extension is restarted with a clean disable → enable, with 2 s pauses, so this cannot happen again when the script is run | No | — |

## Stage 33: dock floats higher, icons centred in the pill (2026-11-28 22:47), user request

Measured first (`reports/probe-dock-layout.txt`): the dock app buttons are as tall as the pill (50 px) and our theme gave them `margin: 4px 1px`, so the top margin pushed them 4 px down and out of the pill: icon gap 11 px above, 1 px below. Script `scripts/stage33-dock-float.sh`, backup `backup/stage33-20261128-224749/`.

| Change | sudo | Rollback |
|---|---|---|
| Dock buttons `margin: 4px 1px` → `0 1px` (source `theme/liquidglass-overrides.css` and both installed themes, LiquidGlass-Dark and -Light), theme reloaded live | No | `bash scripts/stage33-dock-float.sh --rollback backup/stage33-20261128-224749` |
| Dock `heightOffset` −6 → −14: 14 px between the pill and the screen edge (was 6) | No | same |
| The dock extension is restarted with a clean disable → enable (not ReloadXlet, see Stage 32b) | No | — |

Checked (`reports/check-dock-after.txt`, `screenshots/dock-before-crop.png` vs `dock-after-crop.png`): pill 14 px above the edge, icon gaps 7 px above and 5 px below (the open-app dot sits in the bottom gap).

Also asked: why some windows have no red/yellow/green buttons (`reports/probe-titlebars.txt`). Only windows whose title bar Muffin draws (`decorated=true`, e.g. Terminal) get the MacTahoe window theme. Google Chrome and the Claude app (Electron) draw their own frames (`decorated=false`). GTK4/libadwaita apps get no MacTahoe styling at all: `~/.config/gtk-4.0` does not exist (the MacTahoe install in Stage 12 was GTK3/Cinnamon only). Nothing changed yet.

## Stage 34: traffic lights for GTK4/libadwaita apps, dock waits 5.5 s before sinking (2026-11-28 22:54), user request

Correction to Stage 33's note: Linux Mint's libadwaita (1.5.0-2mint3) follows the GTK theme for some apps (the calculator had MacTahoe buttons), but not all: System Monitor (GTK4 + libadwaita) showed libadwaita's grey ×/–/▢ circles (`screenshots/gtk4-titlebar-small.png`). Script `scripts/stage34-gtk4-dock-delay.sh`, backup `backup/stage34-20261128-225404/` (`~/.config/gtk-4.0` did not exist before).

| Change | sudo | Rollback |
|---|---|---|
| `~/.config/gtk-4.0/MacTahoe-Dark` and `MacTahoe-Light`: copies of the GTK4 CSS and assets the reviewed MacTahoe install (Stage 12, commit 1e45e19) had already built in `~/.themes/MacTahoe-*/gtk-4.0`. `~/.config/gtk-4.0/gtk.css` only imports the current one. The installer's `-l` option was not run (it would also install its `gnome-theme-switcher` app) | No | `bash scripts/stage34-gtk4-dock-delay.sh --rollback backup/stage34-20261128-225404` (removes `~/.config/gtk-4.0`) |
| `glass-appearance` (source `scripts/glass-appearance`): light/dark now also switches that import | No | same (restores the previous script) |
| Dock `hideDelay` 800 → 5500 ms: after the pointer leaves the revealed dock (over a maximized window) it waits 5.5 s before sinking. Dock restarted cleanly | No | same |

Checked: System Monitor reopened after the change shows the red/yellow/green buttons and the MacTahoe header (`screenshots/gtk4-titlebar-after.png`). Other GTK4 apps (Celluloid, File Roller, Calendar, Disk Usage, Transmission, Simple Scan) pick it up the next time they start. Still without traffic lights by design: apps that draw their own frame (Chrome, the Claude app, Discord, Steam, LocalSend).

Dock jitter while hovering: not reproduced by me yet; `scripts/record-dock-hover.sh` (read-only) records the dock and pointer every 50 ms while the user hovers.

## Stage 40: LocalSend as a Glass Widgets card (2026-12-01), user request

User: make the LocalSend widget like the other widgets: same category, editable in the Widgets app, with the Liquid Glass look.

| Change | sudo | Rollback |
|---|---|---|
| Glass Widgets gets a fifth kind, **LocalSend** (`desklet.js`, `settings-schema.json`): LocalSend icon, "Drop files to send", "or click to choose", same card and blur as the others. Clicking it runs `glass-localsend-drop --choose` (file picker → LocalSend). The card writes its screen rect to `~/.cache/glass-widgets/localsend.json` (on relayout and a 3 s check; nothing is written unless it changed) and removes it when it is removed or switched to another kind | No | `bash scripts/stage40-localsend-glass-widget.sh --rollback` |
| Widgets app: "＋ LocalSend" button, preview card, default size, auto-arrange order (`editor.html`, `KINDS` in `glass-widgets-editor`) | No | same |
| `glass-localsend-drop` no longer shows its own window. While a drag is going on (XFixes, as in Stage 39) it shows a drop target exactly over each LocalSend card, above all windows, with the card's look; blue rim while hovering, "Sent N items to LocalSend / Pick a device there" after a drop, then it hides. Also fixed: the small title and second line never showed in Stage 39 (Pango does not accept `rgba()` colours) | No | same |
| One LocalSend card added at the bottom left (desklet 6 at 16,632, where the Stage 39 window was); the Stage 39 position file `~/.config/glass-widgets/localsend.json` is removed. One Cinnamon restart (`scripts/stage40-localsend-glass-widget.sh`) | No | same |

Tested (`scripts/test-stage40.sh`): the card renders with the same glass as the others (`screenshots/stage40-card.png`); pressing its button opens the "Send with LocalSend" file picker, which the test closed; the Widgets app shows "＋ LocalSend" and the card in its preview; a real XDND drag from a test window onto the card while a maximized test calculator covered it: drop target shown above at exactly 16,632 302×80, "Sent 1 item to LocalSend", and gone afterwards. LocalSend's selection count stayed at 3 because the test file was already in it from Stage 39.

## Stage 39: LocalSend drop widget (2026-12-01), user request

User: a LocalSend widget to drop files on, instead of looking for LocalSend in the top bar.

Findings first:
- `localsend_app <file…>` opens LocalSend on its Send page with those files selected; when LocalSend is already running the files are added to the open selection (screenshots `localsend-plain`, `localsend-second`: Files 1 → 2).
- A Cinnamon desklet cannot be the drop target: Cinnamon's XDND handler only reports enter/move/leave, never the dropped data, and only over its own panels.

| Change | sudo | Rollback |
|---|---|---|
| `scripts/glass-localsend-drop` → `~/.local/bin`, plus `~/.config/autostart/glass-localsend-drop.desktop` (`scripts/stage39-localsend-widget.sh`). A 260×84 GTK window drawn as the same glass card as the Glass Widgets (light/dark from the Cinnamon theme), keep-below, on all workspaces, not in the taskbar or Alt+Tab, never takes focus. Drop files/folders → `localsend_app <paths>`; click → file chooser; press and drag → move (position saved in `~/.config/glass-widgets/localsend.json`, default bottom-left) | No | `bash scripts/stage39-localsend-widget.sh --rollback` |
| It rises above all windows while a drag is in progress: XFixes tells it whenever the `XdndSelection` gets a new owner (a drag started anywhere); it goes back under windows 0.7 s after the mouse button is released. A first try with a Cinnamon extension listening to Cinnamon's XDND handler never fired over normal windows and was removed | No | same |

Tested with a real XDND drag (a test source window and a virtual pointer, `scripts/test-localsend-drop.sh`) onto the widget while a maximized test calculator covered it: the widget was above during the drag, showed "Sent 1 item to LocalSend", LocalSend's selection went to Files 3, and afterwards the widget was back under windows (`above=false`). Memory: ~32 MB PSS.

**Incident:** the first drop test ran before the widget could rise, while the Claude app's maximized window covered it, so the test file `localsend-drop-test.txt` (one line of text) was dropped onto the Claude app's sidebar. Nothing was typed or sent. Later runs put a maximized test calculator over the widget so a failed lift could only drop on the calculator.

## Stage 38: dock delay 2.67 s, animated Big Brother eye (2026-12-01), user request

| Change | sudo | Rollback |
|---|---|---|
| Dock `hideDelay` 5500 → 2670 ms (`scripts/try-dock-config.sh -10 2670`, one Cinnamon restart). Measured over a maximized test window (`scripts/test-dock-hide-delay.sh`): the dock starts sinking 2.84 s after the pointer leaves (2.67 s + the fade). Hover test: no jitter, no freeze (worst reply 21 ms) | No | `scripts/try-dock-config.sh -10 5500` |
| New extension **Big Brother Eye** (`extensions/big-brother-eye@liquid-glass`, `scripts/stage38-eye.sh`): replaces the menu button's static eye with a Cairo-drawn one in the panel text colour. The pupil follows the pointer anywhere on screen, random blinks (sometimes double), a surveillance sweep after 6 s without pointer movement (8.2 s sweep, 14 s still stare, repeated), the pupil dilates within 110 px, the eye narrows while hovered; tooltip BIG BROTHER IS WATCHING YOU. 30 fps only while something moves, 11 fps otherwise, no redraw when nothing changed. The menu's own icon is kept and put back on disable | No | `bash scripts/stage38-eye.sh --rollback` |

Checked (`scripts/test-eye.sh`, pointer moved by a virtual device): far left → pupil x −2.2, far right → +2.4, bottom → y +1.5, near → pupil 1.99, on the eye → lid 0.55 and pupil 2.29; `screenshots/eye-now-crop.png` (local).

## Stage 36–37: dock restored, then the user's requests re-applied one at a time, each tested (2026-11-28 23:11–23:20)

User: the dock had become worse (full-width glass, no auto-hide, jitter on hover); the task was only the window animations. Approach: restore the last known-good dock, build an automated test, add each request separately.

**Test** (`scripts/test-dock-hover.sh`, `scripts/verify-dock.sh`): moves the real pointer with a Clutter virtual device (bottom edge → onto the dock → sweep across all icons → hold still on one icon 1 s → sweep back → away), records every painted frame (dock position/width, the icons' scale), and counts *icon scale direction flips while the pointer is still* (the jitter) and dock geometry changes; a freeze watch asks Cinnamon every 0.3–0.5 s; after the test it checks the dock hides. The pointer is put back afterwards.

| Configuration | Freeze | Jitter flips (edge / sweep / hold) | Dock hides | Result |
|---|---|---|---|---|
| State before this stage (my Stage 30c–35 dock code) | no | 0 / 8 / 2 | no | ✗ (`reports/dock-hover-before.txt`) |
| **Stage 36:** dock code, settings and theme restored to before today (`scripts/stage36-dock-restore.sh`, Cinnamon restarted) | no | 0 / 0 / 0 | yes (0.8 s) | ✓ (`dock-hover-restored.txt`) |
| + icons centred (margin 0) | no | **7** / 0 / 0 | yes | jitter while the dock rises |
| + Mac Dock FX 1.12: no magnification while the dock moves | no | 0 / … | | fixes the edge jitter |
| + always auto-hide (`autoHide` on) | no | 0 / 10 / 2 | **no** | ✗ the dock never takes control (y stays at Cinnamon's 718, offset not applied) |
| hide over maximized, offset −14, delay 5.5 s | no | 0 / 11 / 2 | **no** | ✗ |
| hide over maximized, offset −6, delay 5.5 s | no | 0 / 0 / 0 | yes (5.5 s) | ✓ |
| **hide over maximized, offset −10, delay 5.5 s** (shipped) | no (worst 20 ms) | 0 / 0 / 0 | yes (5.5 s) | ✓ (`dock-hover-off10-d5500.txt`) |

So the 14 px float (Stage 33) and the always-auto-hide mode each stop this dock extension from managing the panel (it stays at Cinnamon's own position, does not hide, and the magnification fights the stale geometry). Neither cause is understood yet; both are left out.

| Change (shipped) | sudo | Rollback |
|---|---|---|
| Dock code back to the Stage 28 version (`backup/stage30c-20261128-215638/dock-extension.js`, also copied to `extensions/centered-cinnamon-dock-patched.js`). Lost with it: the dock peeking up on minimize (Stage 30c) and its faster rise for that (Stage 32); Magic Lamp still aims at the right icon | No | `bash scripts/stage36-dock-restore.sh --rollback backup/stage36-20261128-231144` |
| Dock settings: float **10 px** (`heightOffset` −10; was −6, Stage 33 tried −14), hide delay **5.5 s**, hides over maximized/fullscreen windows (`autoHide` off) | No | restore `backup/stage37b-20261128-231521/dock-settings.json`, then `scripts/restart-cinnamon.sh` |
| Theme: dock buttons `margin: 0 1px` (icons centred) | No | `bash scripts/stage37-dock-tweaks.sh --rollback backup/stage37-20261128-231246` |
| Mac Dock FX 1.12: magnification paused while the dock panel has a running `y` transition or is not fully opaque | No | `backup/stage37b-20261128-231355/mac-dock-fx/` |
| Dock settings are now applied with one Cinnamon restart (`scripts/restart-cinnamon.sh`, same as Ctrl+Alt+Esc): the dock reads its settings file only when it loads | No | — |

Checked: `screenshots/dock-revealed-final-crop.png` (608 px pill, 10 px above the edge, icons centred, dots below), Cinnamon answering in ≤ 27 ms in every run after the restore.

## Stage 35: dock auto-hide attempt — not finished, two Cinnamon freezes (2026-11-28 23:00–23:05), user request

The user wants the dock to hide always (macOS auto-hide) 5.5 s after the pointer leaves, and reported that it never went down.

**What was wrong (my doing):** Stage 33 and 34 restarted the dock by removing it from `enabled-extensions` and adding it back. Cinnamon caches extension modules by file size (`misc/fileUtils.js`), so the unchanged file came back as the old module whose state `disable()` had torn down; its auto-hide loop never ran again. Evidence: `reports/dock-hover.txt` (dock y 718 and opacity 255 for 25 s, also over a maximized window), `reports/probe-dock-live.txt` (all of the dock's own checks said "hide"), `reports/probe-dock-width.txt` (no change at all after a test window maximized).

| Step | Result |
|---|---|
| `scripts/stage35-dock-autohide.sh`: dock `autoHide` on, `hideOnFullscreen` off, game guard added to the auto-hide branch (`extensions/centered-cinnamon-dock-patched.js`), one ReloadXlet | Cinnamon stopped answering for ~25 s; the log filled with `Gjs-CRITICAL ... sweeping phase of GC` from panel containers (leftovers of more than 10 dock reloads today); afterwards the dock was full width again and did not hide |
| Cinnamon restart (`global.reexec_self()`, same as Ctrl+Alt+Esc), with the user's OK | Clean: all 8 extensions loaded once, no errors. The dock still did not hide; its auto-hide loop had not started |
| Called the dock's own `toggleAutoHide()` once to test | The loop started (dock moved to its 14 px rest position, y 704) but **Cinnamon froze again** for a while |
| Recovery (`scripts/recover-cinnamon-freeze.sh`): dock back to `autoHide` off / `hideOnFullscreen` on; would kill the hung process if Cinnamon did not answer | Cinnamon was answering again by then (14–18 ms), nothing killed |

**State now:** Cinnamon responsive; dock pill 608 px at y 704 (14 px float, icons centred), `hideDelay` 5500, `autoHide` off, `hideOnFullscreen` on. Whether it currently hides over maximized windows is **not verified** (the user was using the PC during the last check). The dock's auto-hide loop freezing Cinnamon is not understood yet. `scripts/stage33-dock-float.sh` and `stage34-gtk4-dock-delay.sh` no longer hot-restart the dock; they ask for a Cinnamon restart instead. Backup before this stage: `backup/stage35-20261128-230026/`.

## Stage 31: Windows shortcuts (2026-11-28 21:42), user request

The user's hands know Windows shortcuts (PrtSc is Fn+P on their keyboard). `scripts/stage31-windows-keys.sh` changes gsettings and two applet hotkeys; the extension `windows-keys@liquid-glass` (source `extensions/windows-keys@liquid-glass/`) handles the ones that need code. Backup: `backup/stage31-20261128-214216/` (dconf dump of all keybindings, menu and sound applet settings).

| Windows key | Now does | How |
|---|---|---|
| Win+Shift+S, PrtSc | Select area → clipboard | media key `area-screenshot-clip` (Ctrl+Shift+PrtSc kept). Super+Shift+S was the sound applet's open key: cleared |
| Win+PrtSc | Full screen → file | `screenshot` (PrtSc had no binding before) |
| Alt+PrtSc / Win+Alt+PrtSc | Window → clipboard / file | `window-screenshot-clip` / `window-screenshot` |
| Win+L | Lock | `screensaver` (Ctrl+Alt+L kept). Looking Glass moved from Super+L to **Super+Alt+L** |
| Win+S | Search (menu) | menu `overlay-key` += `<Super>s`. Desklets moved from Super+S to **Win+W** (Windows' widgets key) |
| Win+R | Run dialog | `panel-run-dialog` (Alt+F2 kept) |
| Win+Up / Win+Shift+Up | Maximize / stretch vertically | `maximize`, `maximize-vertically`; Cinnamon's push-tile-up and move-to-monitor-up cleared (one monitor) |
| Win+Down | Maximized or tiled → restore, otherwise minimize | extension (push-tile-down cleared) |
| Win+M / Win+Shift+M | Minimize all on this workspace / bring them back | extension |
| Win+Tab | All windows (Cinnamon Scale) | `switch-to-workspace-down` (Ctrl+Alt+Down kept) |
| Ctrl+Win+Left/Right | Previous/next workspace | `switch-to-workspace-left/right` (Ctrl+Alt+arrows kept) |
| Win+A | Control Center | extension (opens our applet's menu) |
| Win+I | Settings | extension → `cinnamon-settings` |
| Ctrl+Shift+Esc | System Monitor (Task Manager) | extension → `gnome-system-monitor -p` |
| Win+Alt+R | Screen recording | `toggle-recording` (Ctrl+Shift+Alt+R kept) |
| Already the same before | Win+E Files, Win+D desktop, Win+Left/Right snap, Win+N notifications, Win+P display, Win+. emoji (ibus), Win+1…9 dock apps, Alt+Tab, Alt+F4 | — |

Not available: **Win+V** (clipboard history): Cinnamon has none built in.

Checked (`reports/test-stage30-31b.txt`): every new key is registered in Cinnamon's keybinding manager (`media-keys-24 = <Control><Shift>Print,<Shift><Super>s,Print`, `windows-keys-lg-* …`); the Win+Down logic on a test calculator went maximized → restored → minimized. The Super+Shift+S grab was re-armed after the sound applet released it. Keys were **not** pressed with XTest (the user was using the PC); the user tries them by hand.

Rollback: `bash scripts/stage31-windows-keys.sh --rollback backup/stage31-20261128-214216`.

## Stage 41: angry eye, glass tooltip, glass menu, scrollable widgets editor (2026-12-02), user request

User: make the eye transition smoother, make it look like Bill Cipher when enraged, use the same liquid glass as notifications for the hover tooltip and the main menu, and make the widgets editor scroll.

### Big Brother Eye 1.1 (`extensions/big-brother-eye@liquid-glass/`)

| Change | Rollback |
|---|---|
| One time-based `glare` scalar (0→1) now drives lid, brow tilt, red tint, halo and pupil together: 180 ms smoothstep attack, hold while the menu is open, 300 ms release after it closes. A plain click holds ~300 ms. No single-frame jumps; the old code jumped to full glare on `open-state-changed` | `git checkout -- extensions/big-brother-eye@liquid-glass/extension.js`, sync to `~/.local/share/cinnamon/extensions/big-brother-eye@liquid-glass/`, restart Cinnamon |
| Bill Cipher enraged look: red-hot sclera/halo, deep-red iris, black vertical slit pupil, heavy red brow and a tilted, narrowed lid. Works on dark and light panels | same |
| Coming back from the idle surveillance sweep now blinks once first (`resumeLook`), holding the pupil still until the blink ends, so it no longer spins to the pointer. Edge-triggered: a moving pointer causes one blink, not a storm | same |
| Click still returns `false`, so the menu opens normally; the glare stays for the whole time the menu is open | same |
| Tooltip: fixed the theme selector (`.tooltip` never matched the actor; Cinnamon names it `#Tooltip`), styled it as the notification capsule (same tint, rim, 22 px radius, shadow) and added a pop-in/out animation. With BlurCinnamon's tooltip blur on, the backdrop and label fade together; without it, the whole capsule fades/scales/slides | same + theme rollback below |

Probe: `global.__lgEyeProbe()` → `px py open base pupil tilt glare hover angry sweep resume menu`; `global.__lgEyeAngry()`, `global.__lgEyeIdle(ms)` for tests.
Measured attack: glare `0 → .02 → .09 → .19 → .31 → .45 → .59 → .73 → .84 → .94 → .99 → 1.00` over ~180 ms (max 0.14 per 17 ms); release ~300 ms, max step 0.09 per 20 ms. Menu stayed open 1.8 s with `open=0.26 glare=1.00 pupil=0.95` and then relaxed.

### Glass menu and tooltip (BlurCinnamon + theme)

| Change | Rollback |
|---|---|
| Popup menus: `enable-popup-override` on, Liquid Glass dynamic (blur type 10), tint 30 %, blend `rgb(18,18,24)`, blur intensity 20, radius 22 to match notifications | Old settings + theme in `backup/menu-glass-20261202-000907/`; copy `BlurCinnamon.json` back, restart Cinnamon |
| Tooltips: `enable-tooltips-override` on, **Liquid Glass static (9)**, tint 34 %, blend `rgb(18,18,24)`, intensity 10; only the eye tooltip animates because the patch is attached to that instance. Dynamic Liquid Glass (10) was tried first but left its 323x107 blur-sampling margin visible as a large bar around the 229x31 capsule; the static variant clips exactly to the capsule | same |
| `theme/liquidglass-overrides.css` + `-light.css`: `.tooltip` → `#Tooltip`; menu background 0.42 alpha, radius 22 | same |

### Widgets editor (`apps/glass-widgets-editor/`, installed `~/.local/bin/glass-widgets-editor` + `~/.local/share/glass-widgets/editor.html`)

| Change | Rollback |
|---|---|
| The sidebar content scrolls (wheel/trackpad); Save and Close are pinned in a footer, so no control can be off-screen. Window default 1180×640 instead of 1180×700 so it fits a 768 px-tall screen with the top panel | `git checkout -- apps/glass-widgets-editor/`; copy `editor.html` to `~/.local/share/glass-widgets/`; restore the installed script |

### RAM note

The 500–600 MB jump is OmniRoute's full dashboard, not LocalSend: `omniroute` PSS ≈ 558 MB (main 84 + esbuild 13 + server 461), while the LocalSend helper is ≈ 16 MB. A `serve --headless` drop-in was tried; the real service still used ≈ 488 MB, so it was reverted. No RAM setting is left changed.

### Restore commands for the Stage 0 backup

```bash
B=~/liquid-glass-project/backup/stage0-20261126-175933
gsettings set org.cinnamon enabled-extensions "[]"     # stop all extensions first
dconf load / < "$B/dconf-full.ini"                     # restore every setting
rsync -a "$B/local-share-cinnamon/" ~/.local/share/cinnamon/   # restore extension code
rsync -a "$B/config-cinnamon/" ~/.config/cinnamon/             # restore extension settings
cinnamon --replace &                                   # or press Ctrl+Alt+Esc
```

## Stage 42: Ministry of Truth (minitrue), an on-demand local assistant (2026-12-02), user request

A small custom harness around Ollama: a keyboard bar for quick questions, a full window for longer chats, and a hand-off to OpenCode / Claude / ChatGPT when the request is real software work. The GUI is never started at login. The app is **Ministry of Truth**; the assistant/model is **minitrue**. The first draft was called "Glass AI" and was renamed at the user's request.

| Change | Rollback |
|---|---|
| New `apps/ministry-of-truth/ministry-of-truth` (GTK3, no extra runtime): `--bar` top-centre Spotlight bar, `--full` conversation window, `--ask "…"` one-shot, `--classify "…"`, `--unload`. Answers stream from Ollama; `Esc` closes, `Ctrl+Enter` opens the full window, clicking elsewhere closes the bar. The bar and the full window share one conversation, so escalating in the bar and pressing **Full** keeps the text | `rm ~/.local/bin/ministry-of-truth ~/.local/share/applications/org.liquidglass.MinistryOfTruth.desktop`; remove the widget; delete the Super+G shortcut |
| Model: Ollama alias `minitrue` = `FROM qwen3.5:4b`. It shares the existing blobs (no second 3 GB on disk) but gives the assistant its own name in `ollama list` / `ollama ps` and in the UI | `ollama rm minitrue` |
| Escalation: before touching the model, a conservative regex classifier looks for "buatkan project / aplikasi / game / website / repo", "refactor / debug repo", "deploy / docker / …". Those requests are not sent to the 4B model: the bar explains why, offers **OpenCode / Claude / ChatGPT / Copy prompt**, and copies the prompt. Knowledge questions, explanations and small snippets stay local (`Apa itu RAM?` and `Buatkan fungsi Python untuk membalik string` are simple; `Buatkan project aplikasi kasir lengkap…` and `Tolong debug repo Python saya…` are escalated) | same |
| `keep_alive` 3 minutes (`~/.config/ministry-of-truth/config.json`): after the last question Ollama drops the 3.1 GB model from RAM. `ministry-of-truth --unload` frees it immediately. The Ollama service itself stays enabled (a few MB) so the first question needs no `sudo`; the model is **not** loaded at boot | edit the config, or `ministry-of-truth --unload` |
| New **Ministry of Truth** widget in Glass Widgets (`kind: ai`): the drawn minitrue eye from the user's sketch (lens outline, three-spike crown, two horn lashes at each corner), "MINISTRY OF TRUTH", "minitrue", "Click to ask · local"; a click starts the bar. Added to the editor as **+ Ministry of Truth**. Instance 7 placed at 16,448 | remove the widget in the editor; `git checkout -- desklets/glass-widgets@liquid-glass/` |
| Ministry eye animation (user sketch, right page): the eye tracks the pointer, blinks (60% chance per scheduled blink), squints on hover and does the slow surveillance sweep; the spiked crown drops with the upper lid on every blink/squint (the eyebrow follows the eye, as in the sketch) and floats up for the happy face. While an answer streams it turns **pink** and closes into the sketch's happy squint with a visible shake; the app writes `~/.cache/ministry-of-truth/state.json` (`pid`, `busy`) on every send/stream end, and the widget ignores a stale file whose pid is gone. The crown/horns breathe slightly. | `git checkout -- desklets/glass-widgets@liquid-glass/desklet.js`; `rm ~/.cache/ministry-of-truth/state.json` |
| Menu eye "Game detected" (user sketch, left page): while GameMode's `~/.local/state/glass-profile/saved` exists, the panel eye becomes bored and half-lidded (`LAZY_OPEN` 0.52), blinks more often with a slower tired blink, and looks left and right once every 30 s. It returns to the watching eye when the menu opens or when the pointer really travels (net > 170 px in 1.3 s; jitter does not count), with a wake-up blink. Probe: `global.__lgEyeGaming(true/false)`, `global.__lgEyeLazyLook(ms)`. | `git checkout -- extensions/big-brother-eye@liquid-glass/extension.js` |
| `.desktop` launcher `org.liquidglass.MinistryOfTruth` (bar; actions: full window, unload model) and **Super+G** as a Cinnamon custom keybinding (`custom0`, existing shortcuts preserved). The keybinding is only a shortcut, not an autostart | `gsettings set org.cinnamon.desktop.keybindings custom-list "[]"`; `rm ~/.local/share/applications/org.liquidglass.MinistryOfTruth.desktop` |
| Installer `scripts/stage42-ministry-of-truth.sh` copies the app, launcher, widget and editor HTML, migrates `~/.config/glass-ai` to `~/.config/ministry-of-truth`, creates the `minitrue` alias, updates the Super+G command, then restarts Cinnamon. Installed copies: `~/.local/bin/ministry-of-truth`, `~/.local/share/applications/org.liquidglass.MinistryOfTruth.desktop`, `~/.local/share/cinnamon/desklets/glass-widgets@liquid-glass/` (metadata 1.3), `~/.local/share/cinnamon/extensions/big-brother-eye@liquid-glass/` (metadata 1.2), `~/.local/share/glass-widgets/editor.html` | run the rollback commands in the rows above |

Probe: `ministry-of-truth --classify "…"` prints `simple` or `complex: <reason>`; `ollama ps` lists `minitrue` only while it is loaded; the widget eye reads `~/.cache/ministry-of-truth/state.json`; the panel eye exposes `global.__lgEyeProbe()` plus `__lgEyeGaming` / `__lgEyeLazyLook`. Tested: the widget click and Super+G open the bar, Esc closes it, clicking another window closes it, the model answered in ~2.5 s and the card showed the pink happy face while streaming, the escalation path copied the prompt to the clipboard, Full kept the bar conversation, `ministry-of-truth --unload` left `ollama ps` empty, the bored eye appeared from a real `glass-profile` state file and woke on a 1.3 s pointer sweep, and the angry glare still holds while the menu is open.

## Fix round 2: eye keyframes + minitru language + glass notes (uncommitted local; rollback lines per change)

- **Minitru language (point 5)** — `apps/ministry-of-truth/ministry-of-truth` `SYSTEM` rewritten: English fixed default; answers English even when user writes Indonesian; switches only if user explicitly asks; casual bored-coworker persona; short; old-school emoticons only `:v :/ :) ;) :( TT >:)`; no em dash; no emoji; no made-up answers; +2 few-shot user-Indonesian→English examples; app-level rules (small code OK, no multi-file, no `[[ESCALATE]]`) kept. `py_compile` clean; reinstalled `~/.local/bin/ministry-of-truth`.
  - **Rollback:** `git checkout -- apps/ministry-of-truth/ministry-of-truth`; reinstall previous `~/.local/bin/ministry-of-truth` (prior commit `2dd33b7`), or `scripts/stage42-ministry-of-truth.sh`.
- **Eye keyframes + previews (points 1-4, additive; no eye drawing code changed)** — `eye-v2/eye-keyframes.json` (viewBox 100x50, center 50,25, y down; menu angry normal->4 keyframes same point count; inverted-V downward upper lid `(3,10)->(50,30)->(97,10)` stroke 4, lower `M8 24 Q50 50 92 24`, pupil (50,35) r7 clipped, red `#e03020`, jagged up-outward lashes; minitru happy normal->pupil-grows->lower-lid-lifts->lower-curves-up->closed arch tip-up `M5 34 Q50 -6 95 34` stroke4 pink `#ff6fae`, lower merged, spikes+lashes on top; shake only while answering; original `~/Pictures/menu-ish.pdf` noted as source spec; user sketch lash design retained, not regenerated). Rendered offline with pycairo: `eye-v2/menu-angry-keyframes.png`, `eye-v2/minitru-happy.png`, real size + 8x side by side one row per state. **No Cairo eye drawing code changed; no Cinnamon restart; no visual match claimed.**
  - **Rollback:** `rm -r eye-v2/`.
- **Point 6 (minitru glass) NOT applied** — documented blocker; no new classes invented; existing minitru CSS unchanged in this commit.

## Language fix + constants (fix round 3, local; rollback per change)

- **minitru English-fixed (STEP 1)** `apps/ministry-of-truth/ministry-of-truth`: `temperature` default `0.3->0.6`; one short `Always reply in English.` line at very top of `SYSTEM`; hidden `(reply in English)` appended to every outgoing **user** message (request-build only; stored history not mutated; assistant messages untouched); +3 few-shot user-Indonesian->English pairs; keeps casual persona/short/old-school-emoticons/no-em-dash/no-emoji/no-[[ESCALATE]]; `py_compile` clean; `~/.local/bin/ministry-of-truth` reinstalled identical.
  - **Rollback:** `git checkout -- apps/ministry-of-truth/ministry-of-truth`; reinstall previous `~/.local/bin/ministry-of-truth`; `scripts/stage42-ministry-of-truth.sh`.
- **Blink constants (already in working tree)** `desklets/glass-widgets@liquid-glass/desklet.js`: `BLINK_CHANCE=0.69`,`BLINK_MIN_MS=1800`,`BLINK_MAX_MS=4200` at top.
  - **Rollback:** `git checkout -- desklets/glass-widgets@liquid-glass/desklet.js`.

## Round A wiring: minitru eye uses eye-geometry.js (local; rollback)

- `desklets/glass-widgets@liquid-glass/desklet.js`: imports local pure-Cairo `eye-geometry.js` (`imports.searchPath.push(base); imports['eye-geometry']`, keyframes read via `GLib.file_get_contents`+`JSON.parse` from `eye-keyframes.json`); `drawEye` now calls `drawMinitruEye` (Catmull-Rom lids, generated lashes/spikes/horns, normal->happy1-4 keyframes, 60fps ease-in-out, 120x50->widget scale; tracking=pupil-only `pupilDx/Dy`; blink=`open` eyelid factor; shake=`translate`+rotate while happy; happy pink). **try/catch + `global.logError` once + fallback to `drawEyeLegacy`.** Existing tracking/blink/happy/shake state kept. Menu `extension.js` untouched.
  - **Rollback:** `git checkout -- desklets/glass-widgets@liquid-glass/desklet.js`; remove `eye-geometry.js`/`eye-keyframes.json`.

## Diagnose+fix: minitru eye not showing after restart (local; rollback)

- **Cause:** installed `~/.local/share/cinnamon/desklets/glass-widgets@liquid-glass/` had only `desklet.js`+`metadata`+`settings-schema`; **`eyeGeometry.js` + `eye-keyframes.json` were never installed** and `desklet.js` differed from repo; hyphenated `imports['eye-geometry']` actually works in GJS/CJS, but any failure silently fell back to `drawEyeLegacy`. **No matching Cinnamon log lines** for `eye-geometry`/`eyeGeometry`/`eye-keyframes`/`drawMinitruEye`/`minitru eye`.
- **Fix:** renamed `eye-geometry.js`->`eyeGeometry.js`, `imports.eyeGeometry` (hyphen fallback kept); **copied `desklet.js`, `eyeGeometry.js`, `eye-keyframes.json` into the installed folder** (`diff -q` identical); **visible one-time `global.logError("minitru eye: using legacy, reason: ...")`** while keeping silent `drawEyeLegacy` fallback; `node --check` + `cjs` import test clean.
  - **Rollback:** `git checkout -- desklets/glass-widgets@liquid-glass/`; re-install previous installed `desklet.js`; `rm ~/.local/share/cinnamon/desklets/glass-widgets@liquid-glass/eyeGeometry.js ~/.local/share/cinnamon/desklets/glass-widgets@liquid-glass/eye-keyframes.json`.

## Fix round 4: GJS Cairo camelCase (local; rollback)

- `eyeGeometry.js`: replaced pycairo snake_case with **GJS Cairo camelCase**: `new_path->newPath`, `move_to->moveTo`, `line_to->lineTo`, `curve_to->curveTo`, `close_path->closePath`, `set_source_rgba->setSourceRGBA`, `set_source_rgb->setSourceRGBA`, `set_line_width->setLineWidth`, `set_line_cap->setLineCap`, `set_line_join->setLineJoin`, `fill_preserve->fillPreserve`, `stroke_preserve->strokePreserve`; `save/restore/translate/rotate/scale/arc/clip/fill/stroke` unchanged. Cause of `TypeError: cr.new_path is not a function`. No remaining snake_case.
- Fixed `sc`/`map` scaling bug for `{p}` lash/spike/horn items.
- **Real GJS test (cjs, `imports.cairo`, not node):** `ImageSurface`+`Context`, `drawMinitruEye` for normal + happy1-4 + blink(open=0.5) + shake offset; **0 exceptions**; `surface.writeToPNG`. Mirrored repo->installed; `diff -q` identical; no snake_case left.
  - **Rollback:** `git checkout -- desklets/glass-widgets@liquid-glass/eyeGeometry.js`.

## Tracking polish: smooth gaze, aperture clamp, parallax, narrowing, happy half-strength (local; rollback)

- `eyeGeometry.js` + `desklet.js`. Constants at top: `TRACK_GAZE_LERP=0.15`, `TRACK_HMAX_FRAC=0.40`, `TRACK_VMAX_FRAC=0.25`, `BODY_SHIFT_MIN=1`, `BODY_SHIFT_MAX=2`, `PUPIL_EXTRA`, `PUPIL_NARROW`, `HAPPY_TRACK=0.5`, `GAZE_LERP=0.15`, `PX_RANGE`, `GAZE_PX`, `GAZE_PY`.
- smoothing: `tickEye` target gaze; current `st.gazeX/Y` (+legacy `st.px/py`) lerp `GAZE_LERP=0.15`/frame; no jumping. pupil inside aperture + **clipped to eye shape**; center clamped to ellipse `(hmax=0.40*halfW, vmax=0.25*halfH)`. parallax: body `BODY_SHIFT` 1-2 toward pointer; pupil shifts more (`PUPIL_EXTRA`); **lashes/spikes/horns follow body only**. pupil slightly narrower near far edge (`PUPIL_NARROW`, horizontal scale). tracking runs in happy at half strength (`HAPPY_TRACK=0.5`).
- GJS/CJS real-Cairo test: gaze ±1/0 + happy + blink-frame cases, **0 exceptions**, `writeToPNG`. synced repo->installed; `diff -q` identical; no snake_case. node --check.
  - **Rollback:** `git checkout -- desklets/glass-widgets@liquid-glass/`.

## Style match: minitru look = menu eye, drawing-style ONLY (local; rollback)

- `eyeGeometry.js`. Copied menu `almond(cr,o)` + pupil/ring/dot + style. minitru body **FILLED, no outline**; spikes+horns filled same fill, no outline; **pointed corners; round caps; lashes 0.7/0.5 thin**; **pupil cut-out iris `setOperator(CLEAR)` radius `PUPIL_IRIS=3.1` relative + ring + dot**; **happy pink tint instead of white**; **happy closed arch stroked `HAPPY_ARCH_W=1.5` round caps tip UP, no fill/pupil**; style consts `MENU_STROKE=1.5`,`MENU_LASH_W=0.70`,`PUPIL_IRIS=3.1`,`HAPPY_ARCH_W=1.5`,`HALO_ALPHA=0.40`. Menu eye untouched.
- **Animation NOT changed:** regenerated snapshot `/tmp/opencode/anim-after.json`; lid samples + timings + tracking/blink/shake/state **identical to `/tmp/opencode/anim-before.json`**; only drawing-style constants differ.
- Real cjs/Cairo rendered style-after + side-by-side `/tmp/opencode/style-after/`. **CLEAR note:** pupil CLEAR punches transparent; verify on translucent card bg; not silently worked around. **No pixel diff vs live menu.** synced repo->installed `diff -q` identical. node --check.
  - **Rollback:** `git checkout -- desklets/glass-widgets@liquid-glass/eyeGeometry.js`.


## Style match: minitru look = menu eye, drawing-style ONLY (local; rollback)

- `eyeGeometry.js`. Copied menu `almond(cr,o)` + pupil/ring/dot + style. minitru body **FILLED, no outline**; spikes+horns filled same fill, no outline; **pointed corners; round caps; lashes 0.7/0.5 thin**; **pupil cut-out iris `setOperator(CLEAR)` radius `PUPIL_IRIS=3.1` relative + ring + dot**; **happy pink tint instead of white**; **happy closed arch stroked `HAPPY_ARCH_W=1.5` round caps tip UP, no fill/pupil**; style consts `MENU_STROKE=1.5`,`MENU_LASH_W=0.70`,`PUPIL_IRIS=3.1`,`HAPPY_ARCH_W=1.5`,`HALO_ALPHA=0.40`. Menu eye untouched.
- **Animation NOT changed:** regenerated snapshot `/tmp/opencode/anim-after.json`; lid samples + timings + tracking/blink/shake/state **identical to `/tmp/opencode/anim-before.json`**; only drawing-style constants differ.
- Real cjs/Cairo rendered style-after + side-by-side `/tmp/opencode/style-after/`. **CLEAR note:** pupil CLEAR punches transparent; verify on translucent card bg; not silently worked around. **No pixel diff vs live menu.** synced repo->installed `diff -q` identical. node --check.
  - **Rollback:** `git checkout -- desklets/glass-widgets@liquid-glass/eyeGeometry.js`.

## Fix: minitru eye tracking (smooth, clamped, parallax; local; rollback)

- `eyeGeometry.js`: all tracking tunables consolidated at the top: `TRACK_GAZE_LERP 0.15` per 60fps frame, `TRACK_FRAME_MS 16.667`, `TRACK_HMAX_FRAC 0.40`, `TRACK_VMAX_FRAC 0.25`, `TRACK_BODY_MIN/MAX 1-2 px`, `TRACK_PUPIL_NARROW 0.18`, `TRACK_HAPPY_STRENGTH 0.5`.
- New `computeTracking()`: target gaze clamped to an ellipse inside the lids (40% of eye half-width horizontally, 25% vertically); pupil leads the body; pupil narrows up to 18% at the far edge; body parallax 1-2 px toward the pointer at full deflection; tracking runs at half strength while happy. Exported for tests.
- `drawMinitruEye`: body translate now in device px; pupil offset is exactly the clamped value (removed the old 1.6x overflow); ornaments/lashes/spikes follow the body only; pupil stays clipped to the eye shape.
- `desklet.js`: smoothing is time-based via `gazeAlpha(dt)` (0.15 per 16.667 ms frame = 0.323 at the 40 ms tick), so it feels the same at any tick rate and never jumps; falls back to `GAZE_LERP` if the module is unavailable.
- Verified with real GJS (`cjs`, `imports.cairo`, not node): normal + happy1-4 + blink(open=0.5) + four gaze edges + diagonal + happy half-strength + shake; **15 PNGs, 0 exceptions**; measured `MAX_H_RATIO=1.000000`, `MAX_V_RATIO=1.000000`, `MAX_BODY_PX=2.0000`, `MIN_PUPIL_SCALE_X=0.8200`. Output: `/tmp/opencode/gjstest-tracking-out/`.
  - **Rollback:** `git checkout -- desklets/glass-widgets@liquid-glass/eyeGeometry.js desklets/glass-widgets@liquid-glass/desklet.js`; reinstall the previous installed copies.

## Fix: minitru resting eye looks like the menu eye (16-unit almond + brows; local; rollback)

- **Cause of the flat/squinting look:** the old body drew the approved 120x50 keyframe lids with a uniform `min(w/120, h/50)` scale. In the 38px tile that is `0.3167`, so the 30-unit lid height became ~9.5px, while the menu eye's 10-unit almond at `size/16` is ~23.75px. `st.open` was already 1 at rest, so lid openness was not the cause.
- `eyeGeometry.js`: normal body now uses the exact menu-eye `almond(cr,o)` control points (16-unit space, `size/16`), filled with no outline, pointed corners, plus the menu CLEAR iris ring (3.1) + round pupil dot (1.5, grows to 2.3 on happy1/2), clipped to the body. Happy1..4 still come from the approved 120x50 keyframes, remapped onto the almond (x 15..105 -> 0.8..15.2, y offsets /3); happy4 closed arch tip-up and pink `#ff6fae` stay.
- New brows: separate fill shape above the upper lid with a `0.55`-unit gap -- tall centre spike, two small side spikes, 7 tapered lashes, mirrored curved corner horns; same ink as the body, no outline. Brows follow the upper lid during blink/happy.
- `desklet.js`: draw scale changed from the old 120x50 viewBox to `min(w,h)/16`; shake and tracking plumbing unchanged. **No changes to blink timing/chance, happy sequence, shake, tracking math, or state logic.**
- Verified with real GJS (`cjs`, `imports.cairo`): 9 PNGs, 0 exceptions; body-only normal bbox is exactly the menu normal bbox (`216x150` at test scale, `BODY_HEIGHT_RATIO=1.0000`, `BODY_WIDTH_RATIO=1.0000`). Output: `/tmp/opencode/look-v2/` (`side-by-side-normal.png`, `minitru-happy1..4.png`, `minitru-blink-0.5.png`).
  - **Rollback:** `git checkout -- desklets/glass-widgets@liquid-glass/eyeGeometry.js desklets/glass-widgets@liquid-glass/desklet.js`; reinstall the previous installed copies.

## Fix: minitru look v3 -- 5 natural curved lashes + rebuilt 4-step happy face (local; rollback)

- **Lashes:** replaced the uniform comb with **5** fixed-seed lashes (slots `0.13/0.22/0.42/0.60/0.86` + ~15% jitter, seed `0x51ee71`, so they never re-roll between frames). Each is a thin tapered quadratic stroke (base `0.65`, tip `0.035`, max width under the requested `0.7`), rooted on the brow line with the same `0.55` gap, angled 20-35 degrees outward from the lid normal, curving outward and slightly up. Shortest at the inner corner, longest just past the middle, shorter again toward the outer tip. The 3 spikes and 2 horns use the same ink and taper style.
- **Happy:** no longer warps the old 120x50 keyframes; it is rebuilt from the same 16-unit almond in 4 steps. h1 = normal body with a slightly larger iris cut-out; h2 = lower lid rises over the bottom of the iris; h3 = upper/lower lids form a thin smiling crescent (iris reduced to a sliver); h4 = one pink stroked arch `^`, tip up, `1.5` wide, round caps. Pink tint eases in from h1 to h4.
- The crown/spikes/lashes follow the upper-lid y at every step with the same gap. The h4 arch centreline sits half a line-width below the lid curve, so its **top edge** stays on the lid curve and the crown never overlaps it. Body and crown are left/right symmetric.
- **Animation untouched:** blink timing/chance, happy timing, shake, tracking math and state logic are unchanged; `desklet.js` is unchanged in this commit. Body still matches the menu eye (`BODY_HEIGHT_RATIO=1.0000`, `BODY_WIDTH_RATIO=1.0000`).
- Verified with real GJS (`cjs`, `imports.cairo`, not node): 6 PNGs at **8x**, 0 exceptions; 37-draw happy/blink/gaze sweep, 0 exceptions; tracking clamps `1.000000/1.000000`. Output: `/tmp/opencode/look-v3/`.
  - **Rollback:** `git checkout -- desklets/glass-widgets@liquid-glass/eyeGeometry.js`; reinstall the previous installed copy.

## Fix: minitru look v4 -- dark iris, taller centre spike, thick h3 crescent (local; rollback)

- **Pupil/iris is now opaque dark ink** (`IRIS_INK #1a1a1f`) instead of a `CLEAR` cut-out. On the light glass the CLEAR ring revealed the background and read grey; the dark disc + body-coloured 1.5 dot now matches the menu eye's white -> dark ring -> light pupil pattern at any background. The iris fades into the body between `happy 0.55..0.75` so the h3 crescent does not pop from a dark slit; **h2 keeps the full dark pupil**, only the body tint turns pink-white.
- **Centre spike:** mid spike `2.30` vs side spikes `1.40` (1.64x), lashes capped at `1.20`, so the silhouette is clearly one tall spike + two small ones (measured 19 px vs 12 px at 8x).
- **Happy3/4:** h3 is a stroked `1.1`-wide crescent; the stroke width eases `1.1 -> 1.5` continuously into the h4 arch with the same round caps, so there is no width/shape jump at the h3/h4 step. The stroke's top edge stays on the upper-lid curve, so the crown/lashes keep their `0.55` gap and never overlap the crescent.
- **Animation untouched:** `desklet.js` unchanged; blink/happy timing, shake, tracking math and state logic identical (`TRACK_MAX_H_RATIO=1.000000`, `TRACK_MAX_V_RATIO=1.000000`); body still matches the menu eye (`BODY_HEIGHT_RATIO=1.0000`, `BODY_WIDTH_RATIO=1.0000`).
- Verified with real GJS (`cjs`, `imports.cairo`, not node): normal, h1-h4, blink 0.5 and an 8-frame h2->h4 strip at **8x** and **20 px** tall -- **14 PNGs, 0 exceptions**; 37-draw sweep, 0 exceptions. Output: `/tmp/opencode/look-v4/`.
  - **Rollback:** `git checkout -- desklets/glass-widgets@liquid-glass/eyeGeometry.js`; reinstall the previous installed copy.

## Ministry of Truth: minitru clerk persona (2026-12-03; local; rollback)

- `apps/ministry-of-truth/ministry-of-truth` (766 lines): replaced the old "casual assistant" `SYSTEM` persona with the approved minitru clerk persona (Ministry of Truth, deadpan, records stop in the past, 1-3 sentences, no em dashes, old-school emoticons). The app-level rules are unchanged: small code snippets allowed, no multi-file/project work, no `[[ESCALATE]]` marker. `COMPLEX_RE` and the hidden `\n(reply in English)` user suffix are untouched; the default `'temperature'` stays 0.6.
- Mirrored to `~/.local/bin/ministry-of-truth`; `diff -q` identical; `py_compile` 0. Exactly one `SYSTEM`; old persona text count 0.
- Note: the live user config `~/.config/ministry-of-truth/config.json` sets `"temperature": 0.3`, which overrides the app's 0.6 default. Not changed in this commit.
  - **Rollback:** `git checkout -- apps/ministry-of-truth/ministry-of-truth && cp apps/ministry-of-truth/ministry-of-truth ~/.local/bin/ministry-of-truth`

## Minitru eye: approved 120x76 draft port (2026-12-03; local; rollback)

- `desklets/glass-widgets@liquid-glass/eyeGeometry.js` (546 lines): faithful GJS port of `/home/nandaffa/Downloads/minitru_eye_draft.py` (213 lines). 120x76 viewbox, centre (60,50), HW 45, AMP 26, two-cubic lids, sampled upper-lid normals, filled pointed-corner body, dark-iris/light-ring/dark-dot pupil clipped by the body, 3 spikes (17/8/8), 2 mirrored horns (9), 6 tapered lashes, exact frame table. All numbers are top-level constants; `EYE_STYLE` is exported for the menu eye.
- `desklets/glass-widgets@liquid-glass/desklet.js` (952 lines, +1 net): the existing `drawEye` now scales `min(w/120, h/76)` and centres the 120x76 viewbox. Tracking, blink (69%/check, 1.8-4.2 s), happy state, shake, and the `drawEyeLegacy` try/catch fallback are unchanged.
- Tests (real `cjs` + `imports.cairo` / pycairo): 22 GJS renders + 22 reference renders, **0 exceptions**; **22/22** ink bboxes identical (delta **0 px**, tolerance 2 px); **0** differing pixels; **17/17** logic checks; tracking maxdiff **0.000000**. Installed copies `diff -q` identical.
  - **Rollback:** `git checkout -- desklets/glass-widgets@liquid-glass/eyeGeometry.js desklets/glass-widgets@liquid-glass/desklet.js && cp desklets/glass-widgets@liquid-glass/eyeGeometry.js desklets/glass-widgets@liquid-glass/desklet.js ~/.local/share/cinnamon/desklets/glass-widgets@liquid-glass/`

## Menu eye: shared minitru body, 4-keyframe angry, 12-frame lazy (2026-12-03; local; rollback)

- `extensions/big-brother-eye@liquid-glass/eyeGeometry.js` (new, 546 lines): byte-identical copy of the minitru module (md5 `9ddf5277cf547d43a3f0ff156fa04add`).
- `extensions/big-brother-eye@liquid-glass/extension.js` (1023 lines, +476/-...): new `drawMenuEye` uses the shared 120x76 body/style/pupil; normal is the minitru body with no spikes/horns/lashes and no pink. Angry morphs the almond into a shared-corner inverted-V upper lid + parabolic lower lid over 4 keyframes (normal -> inverted V -> narrow + short sharp jagged red lashes -> very narrow, `#e03020`, crown), 300 ms ease-in-out, white -> red, clean clipped pupil low in the aperture, tracking on. Lazy uses the exact 12-frame cycle `[0.6, 0.5, 0.35, 0.2, 0.1, 0.02, 0.02, 0.1, 0.25, 0.4, 0.55, 0.6]` over 6 s, keeps the 30 s left-right glance, and wakes on >120 px net travel over 1 s (700 ms span) with a 5 px jitter deadband. Existing tracking, blink, sweep, timers, tooltip, menu hooks and GameMode detection are kept; `drawEyeLegacy` is the old 16-unit draw and `draw(a)` falls back with a one-time `menu eye: using legacy, reason: ...` log.
- Tests (real `cjs` + `imports.cairo`): **73** PNGs (36 states x 2 sizes + side-by-side), **0 exceptions**; menu/minitru normal body bbox at 8x both **720x416 px** (design 90x52); side-by-side body **276.92x160 px**; pupil **82x82 px** in both halves; `node --check` 0; repo/installed `diff -q` identical; metadata unchanged.
  - **Rollback:** `git checkout -- extensions/big-brother-eye@liquid-glass/extension.js && rm -f extensions/big-brother-eye@liquid-glass/eyeGeometry.js ~/.local/share/cinnamon/extensions/big-brother-eye@liquid-glass/eyeGeometry.js && cp extensions/big-brother-eye@liquid-glass/extension.js ~/.local/share/cinnamon/extensions/big-brother-eye@liquid-glass/`

## RAM audit: why ~1.7 GB at boot; read-only (2026-12-03; local; rollback)

- Read-only investigation, no system change. `/tmp/opencode/ram/report.md` (top 15, ranked causes, fix commands, undo, guesses) and `scripts/ram-report.sh` (read-only snapshot to `~/ram-reports/<timestamp>.txt`: MemAvailable, top 15, Cinnamon smaps, running/enabled services).
- Finding: **1.7 GB = ~1.1 GB idle baseline + OmniRoute user service (~0.56 GB PSS)**; the current **5.9 GB** is Firefox/OpenCode/Claude/OBS, not the desktop. Cinnamon **290 MB RSS / 202 MB PSS**, HWM 294 MB (no leak), but **48.6% avg / 70% instant CPU** from the 25 fps desklet repaint + 60 fps menu eye; **4** `cinnamon --replace` restarts this boot. Ollama: **10 MB anon**, **2.56 GB reclaimable file cache**, no model loaded. Stage 26 trims hold; no zram; **684 MB** stale swap; PSI **0.00**.
- **No fix applied:** every effective fix is either sudo (`drop_caches`, `swapoff/swapon`) or feature-disabling (disable `omniroute.service`, close Claude, reduce eye redraw, disable `glass-idle`), listed for approval in the report.
  - **Rollback:** `rm -f scripts/ram-report.sh` (no system changes to undo)

## Iris + lash polish: filled gray iris, thicker curved lashes (minitru + menu angry) (local; rollback)

- `eyeGeometry.js` `drawPupil`: **transparent centre rolled back** — now a **filled gray iris disc** (`PUPIL_GRAY`), a **thick gray ring** (`PUPIL_GRAY_RING`, stroke `r*PUPIL_RING_THICK`, at `r*PUPIL_RING_R_SCALE`) and a dark dot (`PUPIL_DOT_COLOR`). No more see-through/black-only look. Constants at top.
- `eyeGeometry.js` `LASH_SPECS`: minitru lashes **thicker** (width 0.8/0.7 → 1.10/1.00) and **curved** (bend 0.9/0.8) so they read as motion, not stiff rods; `LASH_ROT_DEG` 30→32, `LASH_STEPS` 5→8 for smooth taper. Shared `lash()` drives both desklet and menu.
- `extension.js` `ANGRY_LASHES`: angry (menu) lashes **thicker** (1.3/1.1/1.0 → 1.65/1.40/1.28); same curved `G.lash()` + smoother steps. Dynamic while the lid blinks/moves because roots follow the sampled upper lid.
- **Animation untouched:** lid samples `[5,5,5,5,5]`, keyframes, blink timings, tracking, shake, state logic unchanged. Shared `eyeGeometry.js` synced byte-identical to desklet + extension (repo and installed).
- Real cjs/Cairo render test: normal/gaze/blink/happy1-4, **0 exceptions** (`/tmp/opencode/look-out/*.png`). `diff -q` identical. node --check.
  - **Rollback:** `git checkout -- desklets/glass-widgets@liquid-glass/eyeGeometry.js extensions/big-brother-eye@liquid-glass/extension.js`.

## Lashes: much thicker (tip taper kept, longer/bolder) — minitru + menu angry (local; rollback)

- `eyeGeometry.js` `lash()`: taper now stops at `LASH_TIP_KEEP=0.38` (was straight to zero). Lashes read bold along their whole length instead of needle-thin; affects both desklet and menu.
- `LASH_SPECS` (minitru): length 5.0/5.6 → **8.0/9.0**, width 1.0/1.1 → **2.50/2.80** (base ≈ 5.0/5.6 design units after `LASH_WIDTH_SCALE=2.0`).
- `extension.js` `ANGRY_LASHES`: length 6/7/8 → **9/10.5/12**, width 1.28/1.4/1.65 → **4.6/5.0/5.6** (base thickness = width). Bold red crown.
- **Animation untouched:** lid samples, keyframes, blink timings, tracking, shake, state logic unchanged. Shared module synced byte-identical (repo + installed, desklet + extension).
- Real cjs/Cairo render: normal/gaze/blink/happy1-4, **0 exceptions** (`/tmp/opencode/look-out2/*.png`). `diff -q` identical. node --check.
  - **Rollback:** `git checkout -- desklets/glass-widgets@liquid-glass/eyeGeometry.js extensions/big-brother-eye@liquid-glass/extension.js`.

## Eye level + size: body centred in the tile, fit to ink, softer hover, level angry (local; rollback)

- `desklets/glass-widgets@liquid-glass/desklet.js`: the 38x38 area now fits the full ink (`EYE_STYLE.INK_W/INK_H` = 106x70, includes horns/lashes and the +-2 px gaze parallax) and centres the **body** on `(EYE_CX, EYE_CY)` instead of centring the 120x76 viewbox. Body centre moves from y≈22.8 to y=19.0 in the tile (**3.8 px up**); body grows 28.5x16.5 -> **32.3x18.6 px**. Hover squint `0.26 -> 0.12` (open 0.74 -> 0.88), so hovering no longer thins the eye to ~12 px.
- `extensions/big-brother-eye@liquid-glass/extension.js`: the menu icon fits the body (90x52) to the icon with a 5% margin and centres it. At 16 px the body is **14.4x8.3 px** (was 12x6.9) and its centre is exactly the icon centre (was ~1.6 px low). `HOVER_OPEN 0.55 -> 0.72` (hover body 3.8 -> **6.0 px** at 16 px). The angry morph now lifts by **12.5 design units** as it narrows (`ANGRY_LIFT`), so keyframes 3/4 stay level with the normal eye instead of sinking to the bottom edge; the four keyframe shapes and 300 ms timing are unchanged.
- `extensions/big-brother-eye@liquid-glass/eyeGeometry.js`: synced byte-identical to the desklet module (md5 `9fa09a575394bc167332335a8f9a2197`). The repo copy was still the old 6-lash/dark-iris draft while the installed copy already had the current 4-lash/gray-iris style; this removes that repo/installed mismatch and exports `EYE_STYLE.INK_W/INK_H` for the desklet fit.
- Verified with real `cjs`/Cairo on the **installed** copies: menu 16 px and desklet 38 px, normal/hover/angry4/lazy6, **0 exceptions**; menu ink centre **(8,8)**, desklet body centre **19**; `logic_gjs` **17/17**, `menu-eye-test` **73 renders, 0 exceptions**. `node --check` 4/4, `py_compile` 0, installed `diff -q` 5/5, secret scan 0.
  - **Rollback:** `git checkout -- desklets/glass-widgets@liquid-glass/desklet.js desklets/glass-widgets@liquid-glass/eyeGeometry.js extensions/big-brother-eye@liquid-glass/extension.js extensions/big-brother-eye@liquid-glass/eyeGeometry.js && cp desklets/glass-widgets@liquid-glass/desklet.js desklets/glass-widgets@liquid-glass/eyeGeometry.js ~/.local/share/cinnamon/desklets/glass-widgets@liquid-glass/ && cp extensions/big-brother-eye@liquid-glass/extension.js extensions/big-brother-eye@liquid-glass/eyeGeometry.js ~/.local/share/cinnamon/extensions/big-brother-eye@liquid-glass/`

## Angry menu eye: thicker body + larger pupil (local; rollback)

- `extensions/big-brother-eye@liquid-glass/extension.js`: the angry body is no longer a thin crescent. Keyframes 2-4 now use `du/dl = 8/42, 9/43, 10/44`, so the aperture stays **34 design units** tall (was 20 at keyframe 4). At 16 px the red body is **8.8 px tall** instead of 5.2 px, while the corners still stay high enough for the crown.
- The morph lift is now `v * (du + dl) / 2` instead of a fixed `12.5`; this keeps the aperture centre (and the pupil) exactly on `CY` as the body thickens/narrows. The old fixed lift was tuned for the thin crescent.
- Pupil: glare no longer shrinks the state target from 1.5 to 0.95; it stays at **1.5**, and the angry key multipliers are `1.00/0.95/0.90`. At keyframe 4 the pupil radius is **12.15 design units** (diameter **6.3 px** at 16 px) instead of 4.5 design units (2.3 px). The white ring/dark dot are unchanged.
- **Animation/timing untouched:** 300 ms glare morph, blink, tracking, lashes and keyframe timing unchanged. Only the angry body aperture, lift formula and pupil target changed.
- Verified with real `cjs`/Cairo: installed menu 16 px normal/hover/angry4/lazy6 **0 exceptions**; angry4 ink `(1,2)-(15,11)`, normal `(0,3)-(16,13)`, hover `(1,5)-(15,11)`, lazy6 `(0,7)-(16,9)`. `logic_gjs` **17/17**, `api_check` **missing=[]**, `menu-eye-test` **73 renders, 0 exceptions**. `node --check` 1/1, installed `diff -q` identical.
  - **Rollback:** `git checkout -- extensions/big-brother-eye@liquid-glass/extension.js && cp extensions/big-brother-eye@liquid-glass/extension.js ~/.local/share/cinnamon/extensions/big-brother-eye@liquid-glass/`

## Angry menu pupil: slightly smaller, thicker dark ring (2026-12-03; local; rollback)

- `extensions/big-brother-eye@liquid-glass/extension.js`: angry keyframe pupil multipliers are now `1.000/1.000/0.900/0.790` (was `1.000/1.000/0.950/0.900`). At full glare the pupil radius is **10.665** design units (was **12.150**), diameter **21.330** (was **24.300**): **12.2 % smaller**. Keyframe 3 is **12.150** (was **12.825**). At the 16 px test surface the diameter is **3.41 px** (was **3.89 px**).
- Angry only: `drawMenuPupil` now accepts optional ring/dot scales. As the glare rises, the white fill shrinks `0.52 -> 0.42` and the dark dot grows `0.24 -> 0.30` (both lerped by glare; glare 0 is exactly the unchanged shared scales). At keyframe 4 the white hole diameter is **8.96** design units (was **12.64**), the dark ring is **6.19** units thick (was **5.83**; **+6.1 %** absolute, and **58 %** of the radius instead of **48 %**), and the dark dot diameter is **6.40** (was **5.83**). The pupil stays a round, centred disc, not clamped by `fitPupil`, fully inside the 34-unit aperture.
- **Untouched:** angry body thickness (`du/dl = 8/42, 9/43, 10/44`), keyframe timing, lashes, blink, tracking, hover/lazy state and the desklet eye. `eyeGeometry.js` is unchanged (md5 `9fa09a575394bc167332335a8f9a2197` in all four repo/installed copies).
- Verified with real `cjs`/Cairo at 16 px and 8x: normal/hover/angry2/angry3/angry4/lazy6, **0 exceptions**; normal/hover/lazy6 renders are **pixel-identical** to a3505f4, and repo vs installed is **12/12 pixel-identical**. `logic_gjs` **17/17**, `api_check` **missing=[]**, `menu-eye-test` **73 renders, 0 exceptions**. `node --check` 0. Installed `extension.js` `diff -q` identical.
  - **Rollback:** `git checkout -- extensions/big-brother-eye@liquid-glass/extension.js CHANGELOG.md && cp extensions/big-brother-eye@liquid-glass/extension.js ~/.local/share/cinnamon/extensions/big-brother-eye@liquid-glass/`

## OmniRoute lazy start: boot low-RAM, start on AI app launch (local; rollback)

- Added `scripts/with-omniroute` (executable): if `omniroute.service` is not active, run `systemctl --user start --wait omniroute.service` (`timeout 25`, logs to `~/.local/state/omniroute-lazy.log`), then `exec` the requested app. If startup fails it still launches the app.
- `scripts/install-opencode-desktop.sh`: install `~/.local/bin/with-omniroute` and generate OpenCode's `Exec=` to call it. User-installed `ai.opencode.desktop.desktop` is patched the same way.
- System state (not repo files): `systemctl --user disable omniroute.service`; `default.target.wants/omniroute.service` removed. The unit itself still exists and can be started manually. The low-RAM `10-lowram-direct.conf` drop-in remains.
- CLI wrapper `~/.local/bin/opencode` (not repo): shadows `~/.opencode/bin/opencode`, starts OmniRoute on demand; `--version`/`--help` bypass.
- Claude desktop `Exec=` + actions now call `with-omniroute /usr/bin/claude-desktop`. Claude autostart remains `X-GNOME-Autostart-enabled=false`; its Exec uses the wrapper if re-enabled.
- Effect: boot without any AI app returns to ~1.1 GB desktop baseline (~450 MB OmniRoute not loaded); opening OpenCode/Claude starts OmniRoute first, then launches the app.
  - **Rollback:** `systemctl --user enable --now omniroute.service`; remove `~/.local/bin/opencode`; restore `~/.local/share/applications/ai.opencode.desktop.desktop`, `~/.local/share/applications/com.anthropic.Claude.desktop`, `~/.config/autostart/claude-desktop.desktop` from `~/.local/state/omniroute-lazy/backup-*`; `git checkout -- scripts/install-opencode-desktop.sh` and remove `scripts/with-omniroute`.
