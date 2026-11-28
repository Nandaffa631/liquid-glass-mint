#!/bin/bash
# Stage 26: trim background services this PC does not use (RAM at idle). Run as your normal user;
# it asks for your sudo password for the system services. Everything is recorded for rollback.
#
# System services (sudo):
#   cups-browsed   finds network printers automatically            -> disabled (printing itself still works)
#   cups           print server, always running                     -> started on demand (cups.socket/cups.path)
#   touchegg       touchpad gestures (desktop PC, no touchpad)      -> disabled
#   ModemManager   mobile-broadband modems (phone USB tethering does not use it) -> disabled
#   kerneloops     sends kernel crash reports                       -> disabled
# Session autostarts (user level, ~/.config/autostart overrides with Hidden=true):
#   blueman (no Bluetooth hardware), mintreport tray, Evolution calendar alarms, printer tray,
#   Warpinator autostart, Sticky Notes autostart
# User service: obex (Bluetooth file transfer) -> masked
#
# Rollback: bash ~/liquid-glass-project/scripts/stage26-ram-trim-rollback.sh
set -u
[ "$(id -u)" != 0 ] || { echo "ABORT: run as your normal user"; exit 1; }
P="$HOME/liquid-glass-project"
BK="$P/backup/stage26-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
SYS="cups-browsed.service cups.service touchegg.service ModemManager.service kerneloops.service"
AUTO="blueman.desktop mintreport.desktop org.gnome.Evolution-alarm-notify.desktop print-applet.desktop warpinator-autostart.desktop sticky.desktop"

echo "== before"; free -m | sed -n 1,2p
for s in $SYS cups.socket cups.path; do echo "$s $(systemctl is-enabled $s 2>&1) $(systemctl is-active $s 2>&1)"; done > "$BK/system-services.txt"
systemctl --user is-enabled obex.service > "$BK/user-obex.txt" 2>&1 || true
ls "$HOME/.config/autostart/" > "$BK/user-autostart-before.txt"
cat "$BK/system-services.txt"

echo "== system services (sudo)"
sudo systemctl disable --now cups-browsed.service touchegg.service ModemManager.service kerneloops.service
sudo systemctl disable --now cups.service
# disabling cups.service also disables its socket/path units on Ubuntu (sysv sync): enable them AFTER
sudo systemctl enable --now cups.socket cups.path
for s in $SYS cups.socket; do echo "  $s: $(systemctl is-enabled $s 2>&1) / $(systemctl is-active $s 2>&1)"; done

echo "== session autostarts (user level)"
mkdir -p "$HOME/.config/autostart"
for f in $AUTO; do
    src="/etc/xdg/autostart/$f"; dst="$HOME/.config/autostart/$f"
    [ -f "$src" ] || continue
    if [ -f "$dst" ]; then cp -a "$dst" "$BK/autostart-$f"; fi
    { grep -v '^Hidden=' "$src"; echo "Hidden=true"; } > "$dst"
    echo "  off: $f"
done
pkill -f blueman-applet; pkill -f mintreport-tray; pkill -f evolution-alarm-notify
pkill -f "system-config-printer/applet.py"
systemctl --user mask --now obex.service 2>/dev/null && echo "  obex masked"

sleep 3
echo "== after"; free -m | sed -n 1,2p
echo "backup: $BK"
echo "STAGE26 DONE"
