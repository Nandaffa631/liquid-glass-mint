#!/bin/bash
# Stage 19c: Cinnamon's native intellihide had come back on the dock panel ('1:intel') and fights the dock's own
# hide/rise animation. Put it back to the documented state (the dock extension does the hiding), then re-test.
set -u
P="$HOME/liquid-glass-project"
echo "before: $(gsettings get org.cinnamon panels-autohide)"
gsettings set org.cinnamon panels-autohide "['1:false', '2:false']"
echo "after:  $(gsettings get org.cinnamon panels-autohide)"
MARK=$(wc -l < "$HOME/.xsession-errors")
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 12
python3 -I "$P/scripts/test-dock-rise2.py" "$P/screenshots/dockrise" 2>&1 | grep -v "BadRRMode\|X protocol\|class 'Xlib"
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "JS ERROR|dock rise" | grep -v compiz | tail -3
echo "STAGE19C DONE"
