#!/bin/bash
# Test: classic / ziuus / strong Liquid Glass over a wallpaper with sharp lines; restores wallpaper and preset.
set -u
P="$HOME/liquid-glass-project"; S="$P/screenshots"
install -m 755 "$P/scripts/glass-preset" "$HOME/.local/bin/glass-preset"
ORIG="$(gsettings get org.cinnamon.desktop.background picture-uri)"
gsettings set org.cinnamon.desktop.background picture-uri "'file:///usr/share/backgrounds/linuxmint-wallpapers/jpanchal_city.jpg'"
sleep 3
shoot() {
python3 -I - "$1" <<'PY'
import subprocess, sys, time
from Xlib import display, X, XK
from Xlib.ext import xtest
d = display.Display()
def key(n, down): xtest.fake_input(d, X.KeyPress if down else X.KeyRelease, d.keysym_to_keycode(XK.string_to_keysym(n))); d.sync()
def superd(): key('Super_L', True); key('d', True); key('d', False); key('Super_L', False)
superd(); time.sleep(1.6)
subprocess.run(['gnome-screenshot', '-f', sys.argv[1]], stderr=subprocess.DEVNULL)
superd(); time.sleep(0.5)
PY
}
for p in classic ziuus strong; do "$HOME/.local/bin/glass-preset" $p; sleep 2; shoot "$S/stage28-city-$p.png"; done
"$HOME/.local/bin/glass-preset" ziuus
gsettings set org.cinnamon.desktop.background picture-uri "$ORIG"
echo "wallpaper restored: $(gsettings get org.cinnamon.desktop.background picture-uri)"
echo "PRESET TEST DONE"
