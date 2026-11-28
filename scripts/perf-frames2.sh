#!/bin/bash
# Which effect drops frames while dragging? 16 s drags, stats only from 5 s windows fully inside the drag.
#  A: all on   D: Blur off   E: Rounded Corners off
set -u
P="$HOME/liquid-glass-project"; LOG="$HOME/.xsession-errors"
ORIG="$(gsettings get org.cinnamon enabled-extensions)"
without() { python3 -I -c 'import ast,sys; l=ast.literal_eval(sys.argv[1]); print(str([e for e in l if e!=sys.argv[2]]))' "$ORIG" "$1"; }
touch "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null; sleep 3
run() {
  local label="$1" mark
  # perf-drag opens the window, waits 2.5 s, then drags; skip the first stats line (window opening)
  mark=$(wc -l < "$LOG")
  python3 -I "$P/scripts/perf-drag.py" "$label" 16 2>&1 | grep "^\["
  sleep 1
  tail -n +"$((mark+1))" "$LOG" | grep -o 'mdfx frames.*' | sed -n '2,3p' | sed 's/^/   /'
}
run "A all effects"
gsettings set org.cinnamon enabled-extensions "$(without BlurCinnamon@klangman)"; sleep 4
run "D without Blur Cinnamon"
gsettings set org.cinnamon enabled-extensions "$ORIG"; sleep 4
gsettings set org.cinnamon enabled-extensions "$(without RoundedCorners@klangman)"; sleep 4
run "E without Rounded Corners"
# both extensions mark themselves new-install when switched off: clear that before re-enabling
for u in BlurCinnamon@klangman RoundedCorners@klangman; do
  python3 -I -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["new-install"]["value"]=0; json.dump(d,open(p,"w"),indent=4)' "$HOME/.config/cinnamon/spices/$u/$u.json"
done
gsettings set org.cinnamon enabled-extensions "$ORIG"; sleep 4
rm -f "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
echo "extensions: $(gsettings get org.cinnamon enabled-extensions)"
echo "FRAMES2 DONE"
