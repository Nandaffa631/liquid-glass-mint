#!/bin/bash
# Frames during the main-menu open animation only (first 300 ms), 5 opens each:
#  "old": idle work runs during the animation (deferral switched off by temporarily removing the flag)
#  "new": Mac Dock FX 1.7 defers it until after the animation
set -u
P="$HOME/liquid-glass-project"; LOG="$HOME/.xsession-errors"
touch "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null; sleep 4
opens() {
  python3 -I - <<'EOF'
import time
from Xlib import display, X, XK
from Xlib.ext import xtest
d = display.Display()
def tap(n):
    c = d.keysym_to_keycode(XK.string_to_keysym(n))
    xtest.fake_input(d, X.KeyPress, c); xtest.fake_input(d, X.KeyRelease, c); d.sync()
for i in range(5):
    tap("Super_L"); time.sleep(1.2); tap("Escape"); time.sleep(0.9)
EOF
}
mark=$(wc -l < "$LOG"); opens; sleep 1
echo "new (deferred):"; tail -n +"$((mark+1))" "$LOG" | grep -oE "mdfx (menu-anim|menu open).*" | sed 's/^/   /'
rm -f "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null
grep "JS ERROR" "$LOG" | grep -v compiz-windows-effect | tail -3 || true
echo "MENU-ANIM DONE"
