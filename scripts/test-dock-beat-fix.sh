#!/bin/bash
# Install the fixed Mac Dock FX + patched dock, restart Cinnamon, and re-run the hover test with debug logs.
set -u
P="$HOME/liquid-glass-project"; UUID="mac-dock-fx@liquid-glass"
rm -rf "$HOME/.local/share/cinnamon/extensions/$UUID"
cp -r "$P/extensions/$UUID" "$HOME/.local/share/cinnamon/extensions/"
touch "$HOME/.cache/mac-dock-fx-debug"
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false
sleep 10
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
MARK=$(wc -l < "$HOME/.xsession-errors")
echo ">>> moving the pointer onto the Discord icon for 8 s, please don't touch the mouse"
python3 -I "$P/scripts/test-dock-hover.py" 710 741 8 none
sleep 4
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "mdfx|JS ERROR" > "$P/screenshots/beat/log-fix.txt"
rm -f "$HOME/.cache/mac-dock-fx-debug"
bash "$P/scripts/reload-dockfx.sh" >/dev/null   # reload once more so debug logging is off
echo "lines: $(wc -l < "$P/screenshots/beat/log-fix.txt")"
echo "TEST DONE"
