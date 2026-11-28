#!/bin/bash
# Test: reload Mac Dock FX, open the real Shut Down dialog, screenshot it, close it with Escape (= Cancel).
# Never presses Enter (Enter = Shut Down).
set -u
P="$HOME/liquid-glass-project"
bash "$P/scripts/reload-dockfx.sh"
cinnamon-session-quit --power-off >/dev/null 2>&1 &
sleep 2.5
gnome-screenshot -f "$P/screenshots/stage24-power-dialog.png" 2>/dev/null
python3 -I -c "
from Xlib import display, X, XK
from Xlib.ext import xtest
d=display.Display(); kc=d.keysym_to_keycode(XK.string_to_keysym('Escape'))
xtest.fake_input(d, X.KeyPress, kc); xtest.fake_input(d, X.KeyRelease, kc); d.sync()"
sleep 1.5
gnome-screenshot -f "$P/screenshots/stage24-after-cancel.png" 2>/dev/null
echo "POWER DIALOG TEST DONE"
