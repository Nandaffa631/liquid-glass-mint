#!/bin/bash
# Menu resize smoothness: with popup blur (current) vs without, then restore.
set -u
P="$HOME/liquid-glass-project"
BLUR="$HOME/.config/cinnamon/spices/BlurCinnamon@klangman/BlurCinnamon@klangman.json"
cp -a "$BLUR" "$P/backup/blur-before-resize-test.json"
restart() { dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 12; }
touch "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null; sleep 3
python3 -I "$P/scripts/perf-menu-resize.py" "with menu blur" 887 492
python3 -I - "$BLUR" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p)); d["enable-popup-effects"]["value"] = False; json.dump(d, open(p, "w"), indent=4)
EOF
restart
python3 -I "$P/scripts/perf-menu-resize.py" "without menu blur" 887 492
cp -a "$P/backup/blur-before-resize-test.json" "$BLUR"
rm -f "$HOME/.cache/mac-dock-fx-debug"; restart
python3 -I -c 'import json; d=json.load(open("'"$BLUR"'")); print("popup blur restored:", d["enable-popup-effects"]["value"], d["popup-blurType"]["value"])'
python3 -I -c 'import json, os; d=json.load(open(os.path.expanduser("~/.config/cinnamon/spices/menu@cinnamon.org/0.json"))); print("menu size:", d["popup-width"]["value"], "x", d["popup-height"]["value"])'
echo "RESIZE DONE"
