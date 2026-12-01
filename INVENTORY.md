# Liquid Glass desktop: inventory

Everything installed for this setup, with version, source, location and how to remove it. Status as of 2026-11-28. Everything is user-level (no sudo) except items marked **sudo**.

Base system (not changed): Linux Mint 22.3, Cinnamon 6.6.9 (X11), kernel 7.0, Mesa/AMDGPU for an RX 580, DisplayPort screen 1366×768 @ 59.86 Hz (the monitor's only mode).

## Cinnamon extensions (enabled)

| Name | Version | Source | Location | Notes |
|---|---|---|---|---|
| Blur Cinnamon | 2.7.1 | https://github.com/klangman/BlurCinnamon (Spices) | `~/.local/share/cinnamon/extensions/BlurCinnamon@klangman` | Glass blur. General: Liquid Glass (type 10), white tint 14 % (dark) / 58 % (light). Popups and tooltips: Dual Kawase (type 8) |
| Centered Cinnamon Dock | 1.2 + **our patch** | https://github.com/mostlynick3/centered-cinnamon-dock (Spices) | `…/extensions/centered-cinnamon-dock@mostlynick3` | Patched copy: `extensions/centered-cinnamon-dock-patched.js` (the Stage 28 version). Patch: never over games, the dock rises from below, 18/14 px corners, light rim. Settings: float 10 px, hide delay 2.67 s, hides over maximized/fullscreen windows |
| Mac Dock FX | 1.12 | written here, `extensions/mac-dock-fx@liquid-glass` | `…/extensions/mac-dock-fx@liquid-glass` | Magnification (paused while the dock moves), sharp icons, bounce, app dots, menu animation, notifications, menu resize |
| Magic Lamp Effect | 1.0.0 (commit `886a883`) + **our patch** | https://github.com/klangman/CinnamonMagicLamp | `…/extensions/CinnamonMagicLamp@klangman` | Patched copy: `extensions/magic-lamp-patched.js`. Genie into the dock icon, 340 ms, symmetric easing, fade at the icon end, grid 8×24 |
| Glass Motion | 1.0 | written here, `extensions/glass-motion@liquid-glass` | `…/extensions/glass-motion@liquid-glass` | Open, close, maximize, unmaximize, tile animations (replaces Cinnamon's own handlers while enabled) |
| Windows Keys | 1.0 | written here, `extensions/windows-keys@liquid-glass` | `…/extensions/windows-keys@liquid-glass` | Win+↓, Win+M / Win+Shift+M, Win+A, Win+I, Ctrl+Shift+Esc |
| Big Brother Eye | 1.0 | written here, `extensions/big-brother-eye@liquid-glass` | `…/extensions/big-brother-eye@liquid-glass` | Animated eye on the menu button: follows the pointer, blinks, idle surveillance sweep, dilates near the pointer |
| Rounded Corners | 1.0.2 | https://github.com/klangman/CinnamonRoundedCorners (Spices) | `…/extensions/RoundedCorners@klangman` | 12 px window corners |
| Compiz Windows Effect | 2 | https://github.com/linuxmint/cinnamon-spices-extensions | `…/extensions/compiz-windows-effect@hermes83.github.com` | Wobbly windows (moves only; its maximize wobble is off) |

Installed but **not enabled** (from the early stages, safe to delete): CinnamonBurnMyWindows 1.2.1, transparent-panels 4.0.

## Applet

| Name | Version | Source | Contents |
|---|---|---|---|
| Control Center | 1.0 | written here, `applets/control-center@liquid-glass` | Wi-Fi, Do Not Disturb, Night Light, Gaming Mode, Microphone, Appearance (light/dark), StandBy, Sleep, Screenshot, Display, Wallpaper, Settings, volume |

## Desklet

| Name | Version | Source | Contents |
|---|---|---|---|
| Glass Widgets | 1.1 | written here, `desklets/glass-widgets@liquid-glass` | Clock, calendar, system, now playing, LocalSend (5 instances: 4 at the top, LocalSend bottom-left) |

## Themes, icons, cursor, fonts

| Component | Version / commit | Source | Licence |
|---|---|---|---|
| MacTahoe GTK + window theme (Dark and Light) | commit `1e45e19` (2026-09-28) | https://github.com/vinceliuice/MacTahoe-gtk-theme | MIT |
| MacTahoe for GTK4/libadwaita apps | same build | `~/.config/gtk-4.0/MacTahoe-{Dark,Light}` + an import in `~/.config/gtk-4.0/gtk.css` (switched by `glass-appearance`) | MIT |
| LiquidGlass-Dark / LiquidGlass-Light (Cinnamon shell) | written here | MacTahoe + `theme/liquidglass-overrides.css` (+ `-light.css`) | – |
| WhiteSur icon theme (WhiteSur, WhiteSur-dark) | commit `73d8040` (2026-09-10) | https://github.com/vinceliuice/WhiteSur-icon-theme | GPL-3.0 |
| WhiteSur cursors | commit `e190baf` (2025-04-05) | https://github.com/vinceliuice/WhiteSur-cursors | GPL-3.0 |
| Inter / Inter Display (lock-screen clock) | 4.0 (`fonts-inter`, apt) | https://rsms.me/inter | OFL |
| Lock screen | written here | `theme/lockscreen-gtk.css` → `~/.config/gtk-3.0/gtk.css` | – |
| Menu logo (eye) | written here | `theme/icons/liquid-glass-eye-symbolic.svg` | – |

## Scripts

| Command | Location | Purpose |
|---|---|---|
| `glass-appearance light\|dark\|toggle\|status` | `~/.local/bin` (source `scripts/glass-appearance`) | Switch the whole look between light and dark glass |
| `glass-profile gaming\|daily\|status` | `~/.local/bin` (source `scripts/glass-profile`) | Turn heavy effects off/on for games (called by GameMode) |
| `glass-preset classic\|ziuus\|status` | `~/.local/bin` (source `scripts/glass-preset`) | Switch the Liquid Glass style (Blur Cinnamon) |
| `glass-widgets-editor` (**Widgets** app) | `~/.local/bin`, `~/.local/share/glass-widgets/` (source `apps/glass-widgets-editor/`) | Arrange the desktop widgets |
| `glass-standby` | `~/.local/bin` (source `scripts/glass-standby`, `standby/standby.html`) | Full-screen StandBy clock, 6 faces |
| `glass-idle` | `~/.local/bin`, autostart | 15 idle minutes → StandBy, 60 → sleep |
| `glass-localsend-drop` (autostart) | `~/.local/bin` (source `scripts/glass-localsend-drop`) | Drop helper for the LocalSend widget: during a drag (XFixes) it puts a drop target over the card, above all windows; `--choose` opens the file picker; ~32 MB |
| `restart-cinnamon.sh` | `scripts/` | Restart Cinnamon once and wait for it (applies dock settings) |
| `phase6-verify.sh` | `scripts/` | Read-only health check |

## Applications

| App | Version | Source | Location |
|---|---|---|---|
| LocalSend | 1.19.0 | https://localsend.org | `~/.local/opt/localsend_app` |
| Nuclear | 1.56.4 | https://github.com/nukeop/nuclear | `~/.local/opt/nuclear` |
| OpenCode Desktop | 2.4.2 | https://opencode.ai | `~/.local/opt/opencode-desktop/OpenCode.AppImage` |
| OpenCode CLI | 2.4.2 | https://opencode.ai | `~/.opencode/bin/opencode` |
| Steam | `steam-installer` 1.0.0.79 (apt, **sudo**) | Ubuntu multiverse | `~/.steam/debian-installation` |
| Proton | Experimental (default for all games) | Valve | Steam library |
| GameMode | 1.8.1 (apt, **sudo**) | Ubuntu | `~/.config/gamemode.ini` calls `glass-profile` |
| Vulkan 32-bit (`mesa-vulkan-drivers:i386`) | apt, **sudo** | Ubuntu | – |

Tried and removed: SoulSync, Pear.

## System-level changes (sudo)

| File | Purpose | Undo |
|---|---|---|
| `/etc/udev/rules.d/90-liquid-glass-ignore-dead-disk.rules` | Ignores a dead Seagate ST9500325AS disk (reads as 0 bytes) so Suspend/Sleep does not fail | `sudo rm` the file, then reboot |
| `/usr/lib/systemd/system-sleep/liquid-glass-gpu-fan` | After waking from sleep, re-installs the RX 580's automatic fan control (otherwise the fan runs near full speed) | `sudo rm` the file |
| Services switched off: cups-browsed, touchegg, ModemManager, kerneloops; cups made on-demand | Saves RAM; not used on this PC | `scripts/stage26-ram-trim-rollback.sh` |

## Important settings

| Setting | Value |
|---|---|
| Panels | `1:0:bottom` (dock, 50 px) and `2:0:top` (top bar, 28 px); Cinnamon's own panel auto-hide **off** (`['1:false', '2:false']`), the dock handles hiding itself |
| Alt+Tab | `icons`, glass |
| Shortcuts | Super = menu, Super+Space = search, Super+D = show desktop, plus the Windows-style set (README) |
| Menu | 665×425, animation on |
| Window buttons | `close,minimize,maximize:` (traffic lights on the left) |
| Claude desktop app | Autostart off (saves ~1.4 GB at login) |

## Not done (and why)

| Item | Reason |
|---|---|
| RaceRoom test | A 75 GB update was waiting for a better connection. Let Steam finish it, then play with Proton Experimental |
| Dock that always auto-hides | In that mode the dock extension stops managing the panel (it never hides, see CHANGELOG Stages 35–37). Not understood yet |
| Heroic Games Launcher | Only useful with Epic/GOG/Amazon games |
| MangoHud | Needs `sudo apt install mangohud`; optional FPS overlay |
| Gamescope | Not needed: one 60 Hz monitor, fullscreen games already run without the compositor in Gaming Mode |
| Dynamic Island | Music controls are already in the Now Playing widget and the sound applet |

## Backup and rollback

- Every stage has a folder in `backup/` on the machine (not in this repository). None is deleted automatically.
- Per change: the *Rollback* column in [CHANGELOG.md](CHANGELOG.md).
- Back to the original look: the Stage 0 restore commands at the end of the CHANGELOG. **Tested 2026-11-28**: the original themes were applied, then the Liquid Glass look was restored, and every value came back exactly.
- Whole system: Timeshift snapshots `2026-11-26_18-01-02` (before any change) and `2026-11-26_18-44-15` (before Steam).
