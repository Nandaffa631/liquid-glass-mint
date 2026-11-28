#!/bin/bash
# Debug the menu resize hook: debug on, drag the corner, show the log, debug off, restore menu size.
set -u
P="$HOME/liquid-glass-project"; LOG="$HOME/.xsession-errors"
MENU="$HOME/.config/cinnamon/spices/menu@cinnamon.org/0.json"
touch "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null; sleep 4
mark=$(wc -l < "$LOG")
python3 -I "$P/scripts/check-menu-resize.py" "$1" "$2" "$P/screenshots/resize-debug" 2>&1 | grep -v "BadRRMode\|X protocol\|class 'Xlib"
sleep 1
tail -n +"$((mark+1))" "$LOG" | grep -E "mdfx resize|JS ERROR|mdfx menu open|Error" | head -12
echo "requests: $(tail -n +"$((mark+1))" "$LOG" | grep -c 'mdfx resize request')  applied: $(tail -n +"$((mark+1))" "$LOG" | grep -c 'mdfx resize applied')"
rm -f "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null
python3 -I -c 'import json; d=json.load(open("'"$MENU"'")); print("menu size now:", d["popup-width"]["value"], d["popup-height"]["value"])'
echo "DEBUG DONE"
