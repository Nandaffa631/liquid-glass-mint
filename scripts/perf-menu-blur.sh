#!/bin/bash
# Main-menu open animation frames with three popup blur settings (5 opens each), then restore.
#   10 = Liquid Glass dynamic (current), 8 = Dual Kawase dynamic, off = no popup blur
set -u
P="$HOME/liquid-glass-project"; LOG="$HOME/.xsession-errors"
BLUR="$HOME/.config/cinnamon/spices/BlurCinnamon@klangman/BlurCinnamon@klangman.json"
cp -a "$BLUR" "$P/backup/blur-before-menu-test.json"
setb() { python3 -I - "$BLUR" "$1" "$2" <<'EOF'
import json, sys
p, k, v = sys.argv[1], sys.argv[2], sys.argv[3]
d = json.load(open(p)); d[k]["value"] = (v == "true") if v in ("true", "false") else int(v)
json.dump(d, open(p, "w"), indent=4)
EOF
}
opens() { python3 -I - <<'EOF'
import time
from Xlib import display, X, XK
from Xlib.ext import xtest
d = display.Display()
def tap(n):
    c = d.keysym_to_keycode(XK.string_to_keysym(n)); xtest.fake_input(d, X.KeyPress, c); xtest.fake_input(d, X.KeyRelease, c); d.sync()
for i in range(5):
    tap("Super_L"); time.sleep(1.2); tap("Escape"); time.sleep(0.9)
EOF
}
measure() {
  local label="$1" mark; mark=$(wc -l < "$LOG"); opens; sleep 1
  echo "$label: $(tail -n +"$((mark+1))" "$LOG" | grep -oE 'menu-anim frames=[0-9]+ max=[0-9.]+ms >25ms=[0-9]+' | tail -4 | sed 's/menu-anim //' | tr '\n' ' ')"
}
touch "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null; sleep 3
restart() { dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 12; }
measure "liquid glass (10)"
setb popup-blurType 8; restart; measure "dual kawase (8)  "
# (no-blur variant skipped)
cp -a "$P/backup/blur-before-menu-test.json" "$BLUR"
rm -f "$HOME/.cache/mac-dock-fx-debug"; restart
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
echo "BLURTEST DONE"
