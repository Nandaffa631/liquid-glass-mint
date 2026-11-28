#!/bin/bash
# Test the Widgets editor end to end with real clicks: Two columns -> Save -> check the desktop layout
# changed -> Right column -> Save (back to one column) -> Close.
# SAFETY: before every click the editor is raised and must be the active window; otherwise the test stops
# without clicking (an earlier version clicked into whatever window happened to be in front).
set -u
P="$HOME/liquid-glass-project"
pgrep -f "bin/glass-widgets-editor" >/dev/null || { "$HOME/.local/bin/glass-widgets-editor" >/dev/null 2>&1 & sleep 4; }
WID=$(wmctrl -l | awk '$NF=="Widgets"{print $1}' | head -1)
[ -n "$WID" ] || { echo "editor window not found"; exit 1; }
click() {   # $1 $2 = offsets inside the window frame (from the editor screenshot)
    wmctrl -i -a "$WID"; sleep 0.4
    active=$(xprop -root _NET_ACTIVE_WINDOW | awk '{print $NF}')
    if [ "$((active))" != "$((WID))" ]; then echo "ABORT: editor is not the active window, no click sent"; exit 1; fi
    read -r X Y <<< "$(wmctrl -lG | awk -v id="$WID" '$1==id{print $3, $4}')"
    python3 -I -c "
import time
from Xlib import display, X
from Xlib.ext import xtest
d=display.Display()
xtest.fake_input(d, X.MotionNotify, x=$((X + $1)), y=$((Y - 32 + $2))); d.sync(); time.sleep(0.2)
xtest.fake_input(d, X.ButtonPress, 1); xtest.fake_input(d, X.ButtonRelease, 1); d.sync()"
}
echo "before: $(gsettings get org.cinnamon enabled-desklets)"
click 110 514; sleep 0.5          # Two columns (right)
click 110 653; sleep 3            # Save
echo "after two columns: $(gsettings get org.cinnamon enabled-desklets)"
gnome-screenshot -w -f "$P/screenshots/stage28b-editor-twocol.png" 2>/dev/null
click 110 426; sleep 0.5          # Right column
click 110 653; sleep 3            # Save
echo "after right column: $(gsettings get org.cinnamon enabled-desklets)"
click 110 697; sleep 1            # Close
wmctrl -l | grep -q " Widgets$" && echo "editor still open" || echo "editor closed"
echo "EDITOR TEST DONE"
