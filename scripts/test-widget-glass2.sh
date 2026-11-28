#!/bin/bash
# Test: show the widgets and dock glass over a busy wallpaper (confetti), screenshot, then restore the
# user's wallpaper exactly.
set -u
P="$HOME/liquid-glass-project"
ORIG="$(gsettings get org.cinnamon.desktop.background picture-uri)"
echo "orig wallpaper: $ORIG"
gsettings set org.cinnamon.desktop.background picture-uri "'file:///usr/share/backgrounds/linuxmint-wallpapers/jleung_confetti.jpg'"
sleep 3
python3 -I - "$P/screenshots/stage27-glass-busy.png" <<'EOF'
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
gsettings set org.cinnamon.desktop.background picture-uri "$ORIG"
echo "restored: $(gsettings get org.cinnamon.desktop.background picture-uri)"
echo "GLASS TEST 2 DONE"
