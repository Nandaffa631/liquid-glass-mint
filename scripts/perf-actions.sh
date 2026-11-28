#!/bin/bash
# Run perf-actions.py with all effects, without Blur, without Rounded Corners.
set -u
P="$HOME/liquid-glass-project"
ORIG="$(gsettings get org.cinnamon enabled-extensions)"
without() { python3 -I -c 'import ast,sys; l=ast.literal_eval(sys.argv[1]); print(str([e for e in l if e!=sys.argv[2]]))' "$ORIG" "$1"; }
clearflags() { for u in BlurCinnamon@klangman RoundedCorners@klangman; do
  python3 -I -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["new-install"]["value"]=0; json.dump(d,open(p,"w"),indent=4)' "$HOME/.config/cinnamon/spices/$u/$u.json"; done; }
touch "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null; sleep 3
python3 -I "$P/scripts/perf-actions.py" "A all effects"
gsettings set org.cinnamon enabled-extensions "$(without BlurCinnamon@klangman)"; sleep 4
python3 -I "$P/scripts/perf-actions.py" "D no Blur"
clearflags; gsettings set org.cinnamon enabled-extensions "$ORIG"; sleep 4
gsettings set org.cinnamon enabled-extensions "$(without RoundedCorners@klangman)"; sleep 4
python3 -I "$P/scripts/perf-actions.py" "E no Rounded Corners"
clearflags; gsettings set org.cinnamon enabled-extensions "$ORIG"; sleep 4
rm -f "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
echo "extensions: $(gsettings get org.cinnamon enabled-extensions)"
echo "ACTIONS DONE"
