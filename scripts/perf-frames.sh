#!/bin/bash
# Frame-pacing comparison while dragging a window (10.5 s each), with Mac Dock FX's debug frame logger.
#  A: daily (everything on)   B: gaming profile (no blur / rounded corners)   C: daily without the dock extension
set -u
P="$HOME/liquid-glass-project"; LOG="$HOME/.xsession-errors"
setlist() { gsettings set org.cinnamon enabled-extensions "$1"; }
touch "$HOME/.cache/mac-dock-fx-debug"
bash "$P/scripts/reload-dockfx.sh" >/dev/null
sleep 3
run() {
  local label="$1"; local mark; mark=$(wc -l < "$LOG")
  python3 -I "$P/scripts/perf-drag.py" "$label" 10.5 2>&1 | grep "^\["
  sleep 1
  echo "   frames: $(tail -n +"$((mark+1))" "$LOG" | grep -o 'mdfx frames.*' | tail -2 | tr '\n' ' ')"
}
run "A daily, all effects"
"$HOME/.local/bin/glass-profile" gaming >/dev/null; sleep 4
run "B no blur / rounded corners"
"$HOME/.local/bin/glass-profile" daily >/dev/null; sleep 5
ORIG="$(gsettings get org.cinnamon enabled-extensions)"
setlist "$(python3 -I -c 'import ast,sys; l=ast.literal_eval(sys.argv[1]); print(str([e for e in l if e!="centered-cinnamon-dock@mostlynick3"]))' "$ORIG")"; sleep 4
run "C daily without the dock extension"
setlist "$ORIG"; sleep 4
rm -f "$HOME/.cache/mac-dock-fx-debug"
bash "$P/scripts/reload-dockfx.sh" >/dev/null
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
echo "extensions: $(gsettings get org.cinnamon enabled-extensions)"
echo "FRAMES DONE"
