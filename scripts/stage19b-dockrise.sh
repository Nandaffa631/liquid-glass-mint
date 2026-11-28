#!/bin/bash
# Stage 19b: load the patched dock (whole dock rises/sinks) and run the reveal test.
set -u
P="$HOME/liquid-glass-project"
MARK=$(wc -l < "$HOME/.xsession-errors")
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 12
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
python3 -I "$P/scripts/test-dock-rise.py" "$P/screenshots/dockrise" 2>&1 | grep -v "BadRRMode\|X protocol\|class 'Xlib"
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "JS ERROR" | grep -v compiz-windows-effect | tail -3 || true
echo "DOCKRISE DONE"
