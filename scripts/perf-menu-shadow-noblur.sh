#!/bin/bash
# Is the menu's 30 px CSS shadow what makes resizing slow? Build the theme with the menu shadow off,
# restart, run the 500 Hz corner-resize test. (The theme stays shadow-less afterwards; decided after.)
set -u
P="$HOME/liquid-glass-project"; LOG="$HOME/.xsession-errors"
MENU="$HOME/.config/cinnamon/spices/menu@cinnamon.org/0.json"
TMPCSS="$(mktemp)"
python3 -I - "$P/theme/liquidglass-overrides.css" "$TMPCSS" <<'EOF'
import re, sys
s = open(sys.argv[1]).read()
# only the .menu/.popup-menu block
i = s.index(".menu,\n.popup-menu,\n.popup-combo-menu {")
j = s.index("}", i)
block = s[i:j].replace("box-shadow: 0 10px 30px rgba(0, 0, 0, 0.35);", "box-shadow: none;")
open(sys.argv[2], "w").write(s[:i] + block + s[j:])
EOF
NEW="$HOME/.themes/LiquidGlass-Dark"
rm -rf "$NEW/cinnamon"; cp -a "$HOME/.themes/MacTahoe-Dark/cinnamon" "$NEW/cinnamon"
cat "$TMPCSS" >> "$NEW/cinnamon/cinnamon.css"; rm -f "$TMPCSS"
touch "$HOME/.cache/mac-dock-fx-debug"
BLUR="$HOME/.config/cinnamon/spices/BlurCinnamon@klangman/BlurCinnamon@klangman.json"; cp -a "$BLUR" "$P/backup/blur-before-shadow-test.json"
python3 -I -c "import json,sys; p=sys.argv[1]; d=json.load(open(p)); d[\"enable-popup-effects\"][\"value\"]=False; json.dump(d,open(p,\"w\"),indent=4)" "$BLUR"
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 12
python3 -I - <<'EOF'
import time
from Xlib import display, X, XK
from Xlib.ext import xtest
d = display.Display()
def tap(n):
    c = d.keysym_to_keycode(XK.string_to_keysym(n)); xtest.fake_input(d, X.KeyPress, c); xtest.fake_input(d, X.KeyRelease, c); d.sync()
tap("Super_L"); time.sleep(1.0); tap("Escape"); time.sleep(0.8)   # warm-up open
EOF
mark=$(wc -l < "$LOG")
python3 -I "$P/scripts/perf-menu-resize.py" "no menu shadow, no menu blur, 500 Hz" 900 498 500 2>&1 | grep "^\["
echo "size steps applied: $(tail -n +"$((mark+1))" "$LOG" | grep -c 'mdfx resize applied')"
rm -f "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null
python3 -I - "$MENU" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p)); d["popup-width"]["value"] = 665; d["popup-height"]["value"] = 425; json.dump(d, open(p, "w"), indent=4)
EOF
cp -a "$P/backup/blur-before-shadow-test.json" "$BLUR"; dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 12
echo "SHADOW+BLUR DONE"
