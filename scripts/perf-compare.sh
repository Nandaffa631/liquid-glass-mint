#!/bin/bash
# Compare window-drag cost: everything on, then the Gaming profile (blur + rounded corners off), back to daily.
set -u
P="$HOME/liquid-glass-project"
python3 -I "$P/scripts/perf-drag.py" "daily (all effects)"
sleep 2
"$HOME/.local/bin/glass-profile" gaming >/dev/null; sleep 4
python3 -I "$P/scripts/perf-drag.py" "no blur, no rounded corners"
sleep 1
"$HOME/.local/bin/glass-profile" daily >/dev/null; sleep 5
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
echo "PERF DONE"
