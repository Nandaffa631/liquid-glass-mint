#!/bin/bash
# Test: open the Shut Down dialog, click its StandBy button, check the StandBy window appears, then close
# StandBy with pkill (no lock screen). Coordinates from screenshots/stage24-power-dialog.png (1366x768).
set -u
P="$HOME/liquid-glass-project"
cinnamon-session-quit --power-off >/dev/null 2>&1 &
sleep 2.5
python3 -I -c "
import time
from Xlib import display, X
from Xlib.ext import xtest
d=display.Display(); r=d.screen().root.query_pointer(); o=(r.root_x, r.root_y)
xtest.fake_input(d, X.MotionNotify, x=546, y=453); d.sync(); time.sleep(0.25)
xtest.fake_input(d, X.ButtonPress, 1); xtest.fake_input(d, X.ButtonRelease, 1); d.sync()"
ok=""
for _ in $(seq 1 20); do sleep 0.5; wmctrl -l | grep -q " StandBy$" && { ok=1; break; }; done
[ -n "$ok" ] && echo "[OK] StandBy opened from the power dialog" || echo "[FAIL] StandBy did not open"
sleep 1.5; gnome-screenshot -f "$P/screenshots/stage24-standby-from-dialog.png" 2>/dev/null
pkill -f "bin/glass-standby"
echo "CLICK TEST DONE"
