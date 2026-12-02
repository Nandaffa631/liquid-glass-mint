# Liquid Glass for Linux Mint Cinnamon

A macOS Tahoe / iOS "Liquid Glass" look for **Linux Mint 22.3 with Cinnamon 6.6 (X11)**, built on top of an existing install: nothing was reinstalled, and the desktop environment, kernel and drivers were not replaced. Everything is user-level except a few changes marked **sudo**.

This is a personal setup for one machine (Ryzen 5 2600, RX 580, 1366×768 @ 59.86 Hz), documented so that every change can be repeated or undone. The install scripts in `scripts/` expect the project at `~/liquid-glass-project`. Every change, with its rollback, is in [CHANGELOG.md](CHANGELOG.md); versions and sources are in [INVENTORY.md](INVENTORY.md); the full story is in [SUMMARY.md](SUMMARY.md).

## What it includes

| Part | What it does | Built from |
|---|---|---|
| Glass blur | Panels, menus, OSD and tooltips with a (dynamic) Liquid Glass effect | Blur Cinnamon 2.7.1 (Spices) |
| Top bar | Floating glass pill at the top centre: menu, clock, status icons. Maximized windows stay below it | Cinnamon panel + Centered Cinnamon Dock + Mac Dock FX |
| Dock | Floating glass pill at the bottom centre, 10 px above the edge, icons centred. Hides over maximized/fullscreen windows and comes back up with a small spring when the pointer touches the bottom edge; sinks again 2.67 s after the pointer leaves | Centered Cinnamon Dock 1.2 + **our patch** |
| Dock effects | macOS-style magnification (icons grow upward, neighbours spread; paused while the dock moves), launch bounce, dots under open apps, StandBy/Sleep buttons in the power dialog | **Mac Dock FX** (`extensions/mac-dock-fx@liquid-glass`, written here) |
| Minimize | macOS genie: the window funnels into its own dock icon, fades at the icon end; restore is the exact reverse | Magic Lamp (klangman) + **our patch** (`extensions/magic-lamp-patched.js`) |
| Window motion | Open, close, maximize, unmaximize and tiling on one set of cubic-bezier curves; maximize reveals the window instead of stretching its contents | **Glass Motion** (`extensions/glass-motion@liquid-glass`, written here) |
| Menu eye | The menu button is an eye after Orwell's *1984*: the pupil follows the pointer anywhere on screen, it blinks, sweeps like a surveillance camera when you stop moving, dilates when the pointer comes close and narrows when you hover it. Clicking glares red (Bill Cipher). While a game runs it turns into a bored, half-lidded eye with more blinks and a slow left-right glance every 30 s, until the menu opens or the pointer really moves. Tooltip: BIG BROTHER IS WATCHING YOU | **Big Brother Eye** (`extensions/big-brother-eye@liquid-glass`, written here) |
| Lock screen | Glass pill password field, round avatar, glass buttons, large Inter clock | `~/.config/gtk-3.0/gtk.css` (lock screen only), screensaver settings |
| One glass style | Dock, top bar, menus, Control Center, notifications, OSD and tooltips share the same glass, light rim, corners and shadow | `theme/liquidglass-overrides.css`, Blur Cinnamon |
| Themes | **Light and Dark.** Apps and windows: MacTahoe-Light / MacTahoe-Dark (also for GTK4/libadwaita apps). Shell: `LiquidGlass-Light` / `LiquidGlass-Dark` | MacTahoe-gtk-theme, `theme/liquidglass-overrides*.css`, `glass-appearance` |
| Windows | 12 px rounded corners with shadow, wobbly windows, traffic-light buttons on the left (macOS order) | Rounded Corners 1.0.2, Compiz Windows Effect |
| Cursor and icons | macOS-style cursor, app and status icons | WhiteSur cursors, WhiteSur-dark icon theme |
| Spotlight | **Super+Space** opens the menu with search focused | Cinnamon menu hotkey |
| Alt+Tab | A row of app icons on glass, like macOS | Cinnamon switcher (`icons`) + theme |
| Control Center | Wi-Fi, Do Not Disturb, Night Light, Gaming Mode, Microphone, Appearance (light/dark), StandBy, Sleep, Screenshot, Display, Wallpaper, Settings, volume | **Control Center** (`applets/control-center@liquid-glass`, written here) |
| StandBy | Full-screen clock with 6 faces (Liquid Glass; glass Widgets with calendar, now playing and CPU/RAM/GPU; Glass Dial; Analog; Bold; Aurora). Appears after 15 idle minutes; after 1 hour the PC really **sleeps** | `glass-standby`, `glass-idle` (written here) |
| Desktop widgets | Clock, calendar, system (CPU, RAM, GPU/CPU temperature, disk), now playing with controls, LocalSend (drop files on it to send them). Arranged in the **Widgets** app (menu, dock, or right-click a widget → Edit widgets…). Glass, follows light/dark, runs inside Cinnamon (no extra process) | **Glass Widgets** (`desklets/glass-widgets@liquid-glass`) + `apps/glass-widgets-editor` (written here) |
| LocalSend widget | A Glass Widgets card like the others (same glass, added and moved in the **Widgets** app): drop files or folders on it and they open in LocalSend's Send page; click it to pick files. Drops work over maximized apps too: while a drag is going on, a small helper puts a drop target exactly over the card, above all windows | Glass Widgets + **glass-localsend-drop** (`scripts/glass-localsend-drop`, written here), LocalSend 1.19 |
| Ministry of Truth | An on-demand local assistant named **minitrue**. Click the **Ministry of Truth** widget (or press **Super+G**) for a Spotlight-style keyboard bar; `Ctrl+Enter` opens the full conversation window. Short questions are answered by Ollama `minitrue` (an alias of `qwen3.5:4b`); project / multi-file work is handed to OpenCode, Claude or ChatGPT with the prompt copied. The card's minitrue eye (spiked crown, corner horns) tracks the pointer, blinks 60% of the time and turns pink with a visible shake while an answer streams; the crown rides down with the upper lid on every blink and squint, then floats back up, so the lashes follow the eye as in the sketch. Nothing starts at login, and the model leaves RAM 3 minutes after the last question | **Ministry of Truth** (`apps/ministry-of-truth`, written here), Ollama |
| Windows shortcuts | Win+Shift+S, Win+L, Win+M, Win+Tab, Ctrl+Shift+Esc and more (see below) | gsettings + **Windows Keys** (`extensions/windows-keys@liquid-glass`, written here) |
| Gaming | Heavy effects switch off while a game runs (GameMode); the dock never shows over a fullscreen game | `glass-profile` + `~/.config/gamemode.ini` |

## Everyday use

**Keyboard**

| Keys | Action |
|---|---|
| Super | App menu |
| Super+Space / Win+S | Search apps (Spotlight style) |
| Super+D | Show the desktop (same as the button at the right end of the top bar); press again to bring the windows back |
| Super+G | Ministry of Truth quick bar (local minitrue; `Ctrl+Enter` for the full window) |
| Win+Shift+S / PrtSc | Screenshot of an area to the clipboard |
| Win+PrtSc / Alt+PrtSc | Full screen to a file / active window to the clipboard |
| Win+L | Lock the screen |
| Win+W | Show the desktop widgets |
| Win+R / Win+I / Win+A | Run dialog / Settings / Control Center |
| Win+↑ / Win+↓ | Maximize / restore, then minimize |
| Win+M / Win+Shift+M | Minimize all / bring them back |
| Win+Tab / Ctrl+Win+←→ | All windows / switch workspace |
| Ctrl+Shift+Esc | System Monitor (Task Manager) |
| Super+Alt+L | Looking Glass (Cinnamon's debugger) |

Ctrl+Alt+Esc is **not** an everyday shortcut: it restarts Cinnamon when the screen gets stuck (see "Troubleshooting").

**Commands**

- **Glass style:** `glass-preset ziuus` (stronger edge refraction with colour fringing, active) or `glass-preset classic` (the earlier look).
- **Light / dark:** the **Appearance** button in Control Center, or `glass-appearance light | dark | toggle`. Apps, windows, panels, dock, menus, notifications and the glass tint all switch. The lock screen stays dark.
- **StandBy and Sleep:**
  - **Power dialog** (menu → power button): Cancel · **StandBy** · **Sleep** · Restart · Shut Down.
  - **StandBy** (Control Center or the menu): full-screen clock. Left/right arrows or scroll change the face; any other key, a click or moving the mouse leaves.
  - **Sleep** (Control Center), the same as Suspend: the PC really sleeps. Press a key to wake it, then unlock.
  - Automatic: 15 idle minutes → StandBy; 1 hour → Sleep. Skipped while a video plays, a game runs, a window is fullscreen, Gaming Mode is on, or Steam is downloading. Times are in `~/.config/glass-standby/config.json`.
- **Control Center:** the two-toggle icon at the top right. Every button is a real control. Bluetooth and brightness are left out on purpose (no Bluetooth on this PC; a desktop monitor's brightness cannot be set from here).
- **Gaming Mode:** on automatically for games started with `gamemoderun %command%` (Steam launch option); switch it on by hand in Control Center for other games and off again afterwards. While on: no blur, rounded corners or window animations, fullscreen games run without the compositor, and the dock stays away. From a terminal: `glass-profile status | gaming | daily`.
- **Ministry of Truth:** the **Ministry of Truth** desktop widget, the menu/dock launcher, or **Super+G** opens the bar. Type a question, `Enter` sends, `Esc` closes, `Ctrl+Enter` opens the full window. It answers short things locally as **minitrue** and, for a project or multi-file change, offers **OpenCode / Claude / ChatGPT** and copies your prompt instead of trying the 4B model. `ministry-of-truth --unload` frees the model from RAM immediately; `ministry-of-truth --classify "…"` shows how a request would be treated.

## Steam games (Proton)

1. Right-click the game → **Properties → Compatibility** → tick *Force the use of a specific Steam Play compatibility tool* → **Proton Experimental**. If the game misbehaves, try a stable Proton.
2. **General → Launch Options:** `gamemoderun %command%`.
3. Compatibility reports: https://www.protondb.com

Games with EA Javelin anti-cheat (for example skate.) do not run on Linux.

## Troubleshooting

| Problem | Fix |
|---|---|
| The desktop hangs or looks wrong | **Ctrl+Alt+Esc** restarts Cinnamon; windows stay open |
| Cinnamon crashed into "fallback mode" | Click **Yes / Restart Cinnamon** in the dialog |
| Turn off the dock effects | Menu → Extensions → disable *Mac Dock FX* |
| Turn off wobbly windows | Disable it in Extensions and **immediately** press Ctrl+Alt+Esc (leaving it without a restart once crashed Cinnamon) |
| The dock shows over a game | Make sure the game is really fullscreen, or switch Gaming Mode on |
| The dock only fades instead of rising | Cinnamon's own panel auto-hide was probably switched back on in Panel settings. Run `gsettings set org.cinnamon panels-autohide "['1:false', '2:false']"` (the dock handles hiding itself). `phase6-verify.sh` checks this too |
| Changed dock settings do nothing | The dock reads its settings only when it loads: restart Cinnamon once (`scripts/restart-cinnamon.sh` or Ctrl+Alt+Esc). Do not reload the dock extension on its own (see CHANGELOG, Stages 32b–35) |
| GPU fan at full speed after sleep | Handled by `/usr/lib/systemd/system-sleep/liquid-glass-gpu-fan`. Check `journalctl -b -t liquid-glass-gpu-fan` |
| Sleep does not happen (black screen for a moment, then back) | Usually a device refuses to sleep: `journalctl -b \| grep -i "failed to suspend"`. A dead Seagate disk (ST9500325AS) is already ignored via `/etc/udev/rules.d/90-liquid-glass-ignore-dead-disk.rules` |
| Dock effects gone after a Spices update of the dock | The update replaced our patch. Copy `extensions/centered-cinnamon-dock-patched.js` to `~/.local/share/cinnamon/extensions/centered-cinnamon-dock@mostlynick3/6.4/extension.js`, then Ctrl+Alt+Esc |

## Memory

The idle desktop (no apps open) uses about **1.1 GB** with every effect on. The big users are the apps themselves (a browser with video, the Claude desktop app). Services this PC does not need were switched off; printing still works because CUPS starts on demand. To undo that: `bash ~/liquid-glass-project/scripts/stage26-ram-trim-rollback.sh`.

Ministry of Truth does not add an idle process. Its GUI only exists while the bar or the full window is open, and Ollama keeps `minitrue` (qwen3.5:4b, about 3.1 GB) loaded for 3 minutes after the last question; after that the RAM is released. The Ollama service itself stays enabled (a few MB) so the first question does not need `sudo`.

## Going back

Three levels, lightest first:

1. **One part:** every row in [CHANGELOG.md](CHANGELOG.md) has its own *Rollback* column.
2. **All desktop settings:** the Stage 0 backup and the restore commands at the end of the CHANGELOG ("Restore commands for the Stage 0 backup"). Tested.
3. **The whole system:** Timeshift snapshots `2026-11-26_18-01-02` (before any change) and `2026-11-26_18-44-15` (before Steam).

The `backup/`, `screenshots/`, `reports/` and `downloads/` folders exist only on the machine; they are not in this repository (personal data and third-party archives).

## Folder map

| Path | Contents |
|---|---|
| `CHANGELOG.md` | Every change, with how to undo it |
| `INVENTORY.md` | Every component: version, source, location, and what was left out |
| `SUMMARY.md` | Everything in one file: results, components, all stages, problems found |
| `PHASE2_DESIGN.md` | The original design and why each component was chosen |
| `extensions/`, `applets/`, `desklets/`, `apps/`, `standby/`, `theme/` | Code written for this project and the patched copies of third-party extensions |
| `scripts/` | Every stage installer (with rollback), tests and diagnostics, including `phase6-verify.sh` |

Read-only health check of the whole setup:

```bash
bash ~/liquid-glass-project/scripts/phase6-verify.sh
```
