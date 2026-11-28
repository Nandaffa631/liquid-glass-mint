#!/bin/bash
# Stage 16: smooth main menu + macOS notification animations (Mac Dock FX 1.8), then a quick check:
# one test notification (slides in from the right, out to the right) and one menu open.
set -euo pipefail
P="$HOME/liquid-glass-project"
BK="$P/backup/stage16-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
cp -a "$HOME/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass" "$BK/mac-dock-fx"
rm -f "$HOME/.cache/mac-dock-fx-debug"
rm -rf "$HOME/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass"
cp -r "$P/extensions/mac-dock-fx@liquid-glass" "$HOME/.local/share/cinnamon/extensions/"
MARK=$(wc -l < "$HOME/.xsession-errors")
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false || true
sleep 12
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
notify-send -a "Liquid Glass" "Notifikasi baru" "Muncul dari kanan dengan pantulan halus, lalu keluar ke kanan." || true
sleep 0.15; gnome-screenshot -f "$P/screenshots/stage16-notif-in.png" 2>/dev/null || true
sleep 1.2;  gnome-screenshot -f "$P/screenshots/stage16-notif-shown.png" 2>/dev/null || true
sleep 6
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "JS ERROR" | grep -v compiz-windows-effect | tail -5 || true
echo "Backup: $BK"
echo "STAGE 16 DONE"
