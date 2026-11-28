#!/bin/bash
# Re-measure the per-action hitches after the menu fix (Mac Dock FX 1.6), all effects on.
set -u
P="$HOME/liquid-glass-project"
touch "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null; sleep 4
python3 -I "$P/scripts/perf-actions.py" "after menu fix"
rm -f "$HOME/.cache/mac-dock-fx-debug"; bash "$P/scripts/reload-dockfx.sh" >/dev/null
grep "JS ERROR" "$HOME/.xsession-errors" | tail -3 || true
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
echo "AFTER DONE"
