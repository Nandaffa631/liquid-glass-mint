#!/bin/bash
# Menu-only hitch test: with the Mac Dock FX menu fix (1.6) and, for comparison, without it (1.5 behaviour,
# by temporarily restoring the menu applet's own hide-all function through a reload with the fix disabled).
set -u
P="$HOME/liquid-glass-project"
touch "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null; sleep 4
python3 -I "$P/scripts/perf-actions.py" "with menu fix" menu
python3 -I "$P/scripts/perf-actions.py" "with menu fix (2nd run)" menu
rm -f "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null
echo "load: $(cut -d' ' -f1-3 /proc/loadavg)"
grep -c "JS ERROR" "$HOME/.xsession-errors"
echo "MENU DONE"
