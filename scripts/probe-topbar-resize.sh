#!/bin/bash
# Which top-bar applet changes width when the Super menu opens? (debug log, 2 opens), then debug off.
set -u
P="$HOME/liquid-glass-project"; LOG="$HOME/.xsession-errors"
touch "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null; sleep 4
mark=$(wc -l < "$LOG")
python3 -I - <<'EOF'
import time
from Xlib import display, X, XK
from Xlib.ext import xtest
d = display.Display()
def tap(n):
    c = d.keysym_to_keycode(XK.string_to_keysym(n)); xtest.fake_input(d, X.KeyPress, c); xtest.fake_input(d, X.KeyRelease, c); d.sync()
for i in range(2):
    tap("Super_L"); time.sleep(1.2); tap("Escape"); time.sleep(1.0)
EOF
sleep 1
tail -n +"$((mark+1))" "$LOG" | grep -oE "mdfx (topbar|menu open).*"
rm -f "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null
echo "PROBE DONE"
