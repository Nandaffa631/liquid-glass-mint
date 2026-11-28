#!/bin/bash
# Stage 22: StandBy clock + idle timer (15 min -> clock, 60 min -> real sleep), Control Center StandBy/Sleep.
# User level only. Backup first. Does NOT put the PC to sleep during the test.
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"; S="$P/screenshots"
BK="$P/backup/stage22-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
cp -a "$HOME/.local/share/cinnamon/applets/control-center@liquid-glass" "$BK/"
{
  echo "org.cinnamon.desktop.screensaver idle-activation-enabled $(gsettings get org.cinnamon.desktop.screensaver idle-activation-enabled)"
  for k in sleep-display-ac sleep-inactive-ac-timeout; do
    echo "org.cinnamon.settings-daemon.plugins.power $k $(gsettings get org.cinnamon.settings-daemon.plugins.power $k)"; done
} > "$BK/gsettings.txt"
echo "backup: $BK"; cat "$BK/gsettings.txt"

echo "== install =="
mkdir -p "$HOME/.local/share/glass-standby" "$HOME/.config/glass-standby" "$HOME/.config/autostart" "$HOME/.local/share/applications"
install -m 644 "$P/standby/standby.html" "$HOME/.local/share/glass-standby/standby.html"
install -m 755 "$P/scripts/glass-standby" "$HOME/.local/bin/glass-standby"
install -m 755 "$P/scripts/glass-idle" "$HOME/.local/bin/glass-idle"
sed "s|^Exec=glass-standby|Exec=$HOME/.local/bin/glass-standby|" "$P/standby/glass-standby.desktop" > "$HOME/.local/share/applications/glass-standby.desktop"
sed "s|^Exec=glass-idle|Exec=$HOME/.local/bin/glass-idle|" "$P/standby/glass-idle-autostart.desktop" > "$HOME/.config/autostart/glass-idle.desktop"
[ -f "$HOME/.config/glass-standby/config.json" ] || printf '{\n  "face": "glass",\n  "standby_min": 15,\n  "sleep_min": 60\n}\n' > "$HOME/.config/glass-standby/config.json"
cat "$HOME/.config/glass-standby/config.json"
rm -rf "$HOME/.local/share/cinnamon/applets/control-center@liquid-glass"
cp -r "$P/applets/control-center@liquid-glass" "$HOME/.local/share/cinnamon/applets/"

echo "== settings =="
# the StandBy clock replaces Cinnamon's own 15-minute lock (leaving the clock shows the lock screen);
# screen-off moves to 90 min as a safety net (the PC normally sleeps at 60 min); Cinnamon's own
# auto-sleep stays off because glass-idle decides (it skips games, videos and downloads)
gsettings set org.cinnamon.desktop.screensaver idle-activation-enabled false
gsettings set org.cinnamon.settings-daemon.plugins.power sleep-display-ac 5400
gsettings set org.cinnamon.settings-daemon.plugins.power sleep-inactive-ac-timeout 0
echo "lock on suspend: $(gsettings get org.cinnamon.settings-daemon.plugins.power lock-on-suspend)"

MARK=$(wc -l < "$HOME/.xsession-errors")
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 12
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"

echo "== test 1: faces (opened by hand) =="
python3 -I "$P/scripts/test-standby.py" "$S/stage22-face" 2>&1 | grep -v "BadRRMode\|X protocol\|class 'Xlib"

echo "== test 2: idle timer (test copy: clock after 18 s idle, no sleep, no lock). Please don't touch the PC for ~30 s =="
TC="$(mktemp -d)/conf.json"; printf '{"standby_min": 0.3, "sleep_min": 0}\n' > "$TC"
GLASS_IDLE_CONF="$TC" GLASS_STANDBY_NOLOCK=1 "$HOME/.local/bin/glass-idle" & TPID=$!
ok=""
for _ in $(seq 1 45); do sleep 1; wmctrl -l | grep -q " StandBy$" && { ok=1; break; }; done
if [ -n "$ok" ]; then echo "  [OK]   StandBy opened by the idle timer"; sleep 3; gnome-screenshot -f "$S/stage22-idle.png" 2>/dev/null
else echo "  [NOTE] StandBy did not open (input during the test, or a fullscreen/inhibiting app)"; fi
kill "$TPID" 2>/dev/null || true; pkill -f "$HOME/.local/bin/glass-standby" 2>/dev/null || true
tail -3 "$HOME/.cache/glass-idle.log" 2>/dev/null | sed 's/^/  log: /'

echo "== start the real idle timer =="
pkill -f "$HOME/.local/bin/glass-idle" 2>/dev/null || true
setsid "$HOME/.local/bin/glass-idle" >/dev/null 2>&1 < /dev/null &
sleep 1; pgrep -af "bin/glass-idle" | grep -v pgrep | head -2
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "JS ERROR|control-center" | grep -v compiz | tail -3 || true
echo "STAGE22 DONE"
