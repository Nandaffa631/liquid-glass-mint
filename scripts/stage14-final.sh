#!/bin/bash
# Final read-only verification, then a lock-screen check. The screen is LEFT LOCKED (the user is away;
# only they can unlock it with their own password). Nothing here types or reads a password.
set -u
P="$HOME/liquid-glass-project"
bash "$P/scripts/phase6-verify.sh" 2>&1 | grep -E "FAIL|NOTE|OK\]|GPU|VRAM|JS ERROR|Report"
echo "workarea: $(xprop -root _NET_WORKAREA)"
echo "screensaver: $(cinnamon-screensaver-command -q 2>&1 | head -1)"

echo "== lock screen check =="
cinnamon-screensaver-command --lock
sleep 4
gnome-screenshot -f "$P/screenshots/stage14-lock-idle.png" 2>/dev/null || true
# wake it (pointer move only) so the password box shows, screenshot, then let it fall back asleep
python3 -I - <<'EOF'
import time
from Xlib import display, X
from Xlib.ext import xtest
d = display.Display()
for x in (600, 640, 683):
    xtest.fake_input(d, X.MotionNotify, x=x, y=384); d.sync(); time.sleep(0.15)
EOF
sleep 2
gnome-screenshot -f "$P/screenshots/stage14-lock-awake.png" 2>/dev/null || true
echo "screensaver: $(cinnamon-screensaver-command -q 2>&1 | head -1)"
echo "FINAL DONE"
