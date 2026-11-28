#!/bin/bash
# Stage 20b: light mode uses Blur's general tint (panels/dock/notifications/Alt+Tab/OSD), Alt+Tab label colour.
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"
NEW="$HOME/.themes/LiquidGlass-Light"
rm -rf "$NEW/cinnamon"; cp -a "$HOME/.themes/MacTahoe-Light/cinnamon" "$NEW/cinnamon"
cat "$P/theme/liquidglass-overrides.css" "$P/theme/liquidglass-overrides-light.css" >> "$NEW/cinnamon/cinnamon.css"
install -m 755 "$P/scripts/glass-appearance" "$HOME/.local/bin/glass-appearance"
MARK=$(wc -l < "$HOME/.xsession-errors")
"$HOME/.local/bin/glass-appearance" light; sleep 4
python3 -I "$P/scripts/test-appearance.py" "$P/screenshots/stage20b-light" "${CC_X:-814}" "${CC_Y:-17}" 2>&1 | grep -v "BadRRMode\|X protocol\|class 'Xlib"
"$HOME/.local/bin/glass-appearance" dark; sleep 3
"$HOME/.local/bin/glass-appearance" status
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "JS ERROR|CinnamonDBus" | grep -v compiz | tail -5 || true
echo "STAGE20B DONE"
