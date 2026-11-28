#!/bin/bash
# Menu resize with Mac Dock FX 1.9 (one resize per frame), at 120 Hz and 500 Hz pointer input.
# Restores the menu size the user had (665 x 425) afterwards.
set -u
P="$HOME/liquid-glass-project"
MENU="$HOME/.config/cinnamon/spices/menu@cinnamon.org/0.json"
restart() { dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 12; }
setsize() { python3 -I - "$MENU" "$1" "$2" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p)); d["popup-width"]["value"] = int(sys.argv[2]); d["popup-height"]["value"] = int(sys.argv[3]); json.dump(d, open(p, "w"), indent=4)
EOF
}
setsize 665 425
touch "$HOME/.cache/mac-dock-fx-debug"
rm -rf "$HOME/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass"; cp -r "$P/extensions/mac-dock-fx@liquid-glass" "$HOME/.local/share/cinnamon/extensions/"
restart
python3 -I "$P/scripts/perf-menu-resize.py" "1.9, 120 Hz" 887 492 120
python3 -I "$P/scripts/perf-menu-resize.py" "1.9, 500 Hz" 887 492 500
rm -f "$HOME/.cache/mac-dock-fx-debug"
setsize 665 425
restart
python3 -I -c 'import json; d=json.load(open("'"$MENU"'")); print("menu size:", d["popup-width"]["value"], "x", d["popup-height"]["value"])'
grep "JS ERROR" "$HOME/.xsession-errors" | grep -v compiz-windows-effect | tail -3 || true
echo "RESIZE2 DONE"
