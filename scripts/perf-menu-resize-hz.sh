#!/bin/bash
# Menu resize smoothness with Mac Dock FX (park off-screen buttons + one resize per frame), 500 Hz input.
set -u
P="$HOME/liquid-glass-project"; LOG="$HOME/.xsession-errors"
MENU="$HOME/.config/cinnamon/spices/menu@cinnamon.org/0.json"
touch "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null; sleep 4
mark=$(wc -l < "$LOG")
python3 -I "$P/scripts/perf-menu-resize.py" "resize, 125 Hz" 900 498 125 2>&1 | grep "^\["
sleep 1
python3 -I "$P/scripts/perf-menu-resize.py" "resize, 1000 Hz" 900 498 1000 2>&1 | grep "^\["
sleep 1
echo "size steps applied during the drag: $(tail -n +"$((mark+1))" "$LOG" | grep -c 'mdfx resize applied')"
tail -n +"$((mark+1))" "$LOG" | grep -oE "mdfx paint.*" | sed -n "2,4p"
tail -n +"$((mark+1))" "$LOG" | grep -oE "[0-9:.]+: JS LOG.*mdfx resize applied" | sed -n '5,12p' | grep -oE "^[0-9:.]+" | tr '\n' ' '; echo
rm -f "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null
python3 -I - "$MENU" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p)); print("menu size after test:", d["popup-width"]["value"], d["popup-height"]["value"])
d["popup-width"]["value"] = 665; d["popup-height"]["value"] = 425; json.dump(d, open(p, "w"), indent=4)
EOF
echo "RESIZE3 DONE"
