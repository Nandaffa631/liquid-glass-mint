#!/bin/bash
# Screenshot the main menu with popup blur type 8 (Dual Kawase dynamic), to see whether type 10 ever blurred menus.
set -u
P="$HOME/liquid-glass-project"
BLUR="$HOME/.config/cinnamon/spices/BlurCinnamon@klangman/BlurCinnamon@klangman.json"
cp -a "$BLUR" "$P/backup/blur-before-blurtype-test.json"
python3 -I -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["popup-blurType"]["value"]=8; json.dump(d,open(p,"w"),indent=4)' "$BLUR"
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 12
python3 -I - "$P/screenshots/popup-type8.png" <<'EOF'
import subprocess, sys, time
from Xlib import display, X, XK
from Xlib.ext import xtest
d = display.Display()
def tap(n):
    c = d.keysym_to_keycode(XK.string_to_keysym(n)); xtest.fake_input(d, X.KeyPress, c); xtest.fake_input(d, X.KeyRelease, c); d.sync()
tap("Super_L"); time.sleep(1.5)
subprocess.run(["gnome-screenshot", "-f", sys.argv[1]], stderr=subprocess.DEVNULL)
tap("Escape"); time.sleep(0.5)
EOF
echo "TYPE8 DONE (blur file left at type 8 for now; backup in backup/blur-before-blurtype-test.json)"
