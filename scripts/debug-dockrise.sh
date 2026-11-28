#!/bin/bash
# Temporary: restart Cinnamon, run the sampled reveal test, print the LGPOP debug log lines.
MARK=$(wc -l < "$HOME/.xsession-errors")
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 12
python3 -I "$HOME/liquid-glass-project/scripts/test-dock-rise2.py" "$HOME/liquid-glass-project/screenshots/dockrise" 2>&1 | grep -v "BadRRMode\|X protocol\|class 'Xlib"
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "LGPOP|JS ERROR" | cut -c1-260 | head -40
echo "DEBUG DONE"
