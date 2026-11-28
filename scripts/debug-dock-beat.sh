#!/bin/bash
# Reproduce the "beat" when hovering one dock icon, with debug logging on. Pointer is restored afterwards.
set -u
P="$HOME/liquid-glass-project"
touch "$HOME/.cache/mac-dock-fx-debug"
bash "$P/scripts/reload-dockfx.sh" >/dev/null
sleep 2
mkdir -p "$P/screenshots/beat"
MARK=$(wc -l < "$HOME/.xsession-errors")
python3 -I "$P/scripts/test-dock-hover.py" 710 741 6 "${1:-none}"
sleep 1
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "mdfx|lg-pop|JS ERROR" > "$P/screenshots/beat/log.txt"
wc -l "$P/screenshots/beat/log.txt"
rm -f "$HOME/.cache/mac-dock-fx-debug"
echo "DEBUG DONE"
