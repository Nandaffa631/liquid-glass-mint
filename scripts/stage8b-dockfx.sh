#!/bin/bash
# Stage 8b: crisp magnified icons, dock pop-up animation, no dock reveal over fullscreen games.
# The dock file itself was already patched (backup in backup/stage8b-*); this installs Mac Dock FX 1.1 and restarts Cinnamon.
set -euo pipefail
P="$HOME/liquid-glass-project"
UUID="mac-dock-fx@liquid-glass"
rm -rf "$HOME/.local/share/cinnamon/extensions/$UUID"
cp -r "$P/extensions/$UUID" "$HOME/.local/share/cinnamon/extensions/"
MARK=$(wc -l < "$HOME/.xsession-errors" 2>/dev/null || echo 0)
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false || true
sleep 9
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
echo "== log lines from the dock / Mac Dock FX (no 'JS ERROR' = good) =="
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" 2>/dev/null | grep -iE "mac-dock-fx|centered-cinnamon-dock|JS ERROR" | tail -20 || true
gnome-screenshot -f "$P/screenshots/stage8b-rest.png" 2>/dev/null || true
echo "STAGE 8b DONE"
