#!/bin/bash
# Is the main menu blurred (a) with Mac Dock FX off, (b) with it on? Screenshot each, then restore.
set -u
P="$HOME/liquid-glass-project"
ORIG="$(gsettings get org.cinnamon enabled-extensions)"
shot() { python3 -I - "$1" <<'EOF'
import subprocess, sys, time
from Xlib import display, X, XK
from Xlib.ext import xtest
d = display.Display()
def tap(n):
    c = d.keysym_to_keycode(XK.string_to_keysym(n)); xtest.fake_input(d, X.KeyPress, c); xtest.fake_input(d, X.KeyRelease, c); d.sync()
tap("Super_L"); time.sleep(1.5)
subprocess.run(["gnome-screenshot", "-f", sys.argv[1]], stderr=subprocess.DEVNULL)
tap("Escape"); time.sleep(0.6)
EOF
}
gsettings set org.cinnamon enabled-extensions "$(python3 -I -c 'import ast,sys; l=ast.literal_eval(sys.argv[1]); print(str([e for e in l if e!="mac-dock-fx@liquid-glass"]))' "$ORIG")"
sleep 3; shot "$P/screenshots/bisect-fx-off.png"
gsettings set org.cinnamon enabled-extensions "$ORIG"
sleep 4; shot "$P/screenshots/bisect-fx-on.png"
echo "extensions: $(gsettings get org.cinnamon enabled-extensions)"
echo "BISECT DONE"
