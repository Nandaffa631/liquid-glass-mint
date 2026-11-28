#!/bin/bash
# Stage 16b: install the Blur-compatible notification animation and check nothing is left behind.
set -u
P="$HOME/liquid-glass-project"
rm -rf "$HOME/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass"
cp -r "$P/extensions/mac-dock-fx@liquid-glass" "$HOME/.local/share/cinnamon/extensions/"
MARK=$(wc -l < "$HOME/.xsession-errors")
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false
sleep 12
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
gnome-screenshot -f "$P/screenshots/stage16b-before.png" 2>/dev/null
notify-send -a "Liquid Glass" "Notifikasi baru" "Muncul dari pojok kanan atas, keluar ke kanan." || true
sleep 1.5; gnome-screenshot -f "$P/screenshots/stage16b-shown.png" 2>/dev/null
sleep 7;   gnome-screenshot -f "$P/screenshots/stage16b-after.png" 2>/dev/null
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "JS ERROR" | grep -v compiz-windows-effect | tail -5 || true
echo "STAGE 16b DONE"
