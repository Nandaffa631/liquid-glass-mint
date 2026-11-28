#!/bin/bash
# Recovery (Stage 35b): Cinnamon froze right after the dock's auto-hide loop was switched on. Puts the dock back to
# the mode that last worked (hide only over maximized windows), and if Cinnamon still does not answer, kills the
# hung cinnamon process so cinnamon-launcher starts it again (windows stay open, as after a crash).
P="$HOME/liquid-glass-project"
DS="$HOME/.config/cinnamon/spices/centered-cinnamon-dock@mostlynick3/centered-cinnamon-dock@mostlynick3.json"
python3 -I - "$DS" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p)); b = d["panel-settings"]["value"]["monitor0_bottom"]
b["autoHide"] = False; b["hideOnFullscreen"] = True
json.dump(d, open(p, "w"), indent=4)
print("dock settings:", {k: b[k] for k in ("autoHide", "hideOnFullscreen", "hideDelay")})
EOF
alive() { gdbus call --session --timeout 3 --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "1" >/dev/null 2>&1; }
if alive; then echo "Cinnamon answers"; exit 0; fi
echo "Cinnamon does not answer"
pgrep -a cinnamon-launcher || echo "WARNING: no cinnamon-launcher"
PID=$(pgrep -x cinnamon | head -1)
echo "hung cinnamon pid: $PID"
[ -n "$PID" ] && kill -9 "$PID"
for i in $(seq 1 30); do sleep 1; if alive; then echo "Cinnamon is back after ${i}s (pid $(pgrep -x cinnamon | head -1))"; exit 0; fi; done
echo "Cinnamon not back after 30 s"; pgrep -a cinnamon
