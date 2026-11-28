#!/bin/bash
# Stage 11b: Control Center gets its own two-toggle glyph; tidy the WhiteSur fallback list (Mint-Y-Dark does not exist here).
set -euo pipefail
P="$HOME/liquid-glass-project"; UUID="control-center@liquid-glass"
for t in WhiteSur WhiteSur-dark WhiteSur-light; do
  sed -i 's/^Inherits=.*/Inherits=Mint-Y,Adwaita,hicolor/' "$HOME/.local/share/icons/$t/index.theme"
done
grep -H '^Inherits' "$HOME/.local/share/icons/WhiteSur-dark/index.theme"
rm -rf "$HOME/.local/share/cinnamon/applets/$UUID"
cp -r "$P/applets/$UUID" "$HOME/.local/share/cinnamon/applets/"
MARK=$(wc -l < "$HOME/.xsession-errors")
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false || true
sleep 10
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -iE "control-center|JS ERROR" | tail -5 || true
gnome-screenshot -f "$P/screenshots/stage11b.png" 2>/dev/null || true
echo "STAGE 11b DONE"
