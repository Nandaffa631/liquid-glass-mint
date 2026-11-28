#!/bin/bash
# Test: is the widget glass real? Move the clock widget over the bright curve of the wallpaper (left side),
# show the desktop, screenshot, then put everything back exactly as it was.
set -u
P="$HOME/liquid-glass-project"
ORIG="$(gsettings get org.cinnamon enabled-desklets)"
echo "orig: $ORIG"
gsettings set org.cinnamon enabled-desklets "$(echo "$ORIG" | sed "s/glass-widgets@liquid-glass:1:1040:48/glass-widgets@liquid-glass:1:20:330/")"
sleep 3
python3 -I - "$P/screenshots/stage27-glass-test.png" <<'EOF'
import subprocess, sys, time
from Xlib import display, X, XK
from Xlib.ext import xtest
d = display.Display()
def key(n, down): xtest.fake_input(d, X.KeyPress if down else X.KeyRelease, d.keysym_to_keycode(XK.string_to_keysym(n))); d.sync()
def superd(): key('Super_L', True); key('d', True); key('d', False); key('Super_L', False)
superd(); time.sleep(1.5)
subprocess.run(['gnome-screenshot', '-f', sys.argv[1]], stderr=subprocess.DEVNULL)
superd(); time.sleep(0.5)
EOF
gsettings set org.cinnamon enabled-desklets "$ORIG"
sleep 2
echo "restored: $(gsettings get org.cinnamon enabled-desklets)"
echo "GLASS TEST DONE"
