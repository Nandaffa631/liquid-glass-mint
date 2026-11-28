#!/bin/bash
# Stage 17: make the measured fixes permanent: theme without the menu shadow, Mac Dock FX 1.9, debug off.
set -euo pipefail
P="$HOME/liquid-glass-project"
NEW="$HOME/.themes/LiquidGlass-Dark"
rm -rf "$NEW/cinnamon"; cp -a "$HOME/.themes/MacTahoe-Dark/cinnamon" "$NEW/cinnamon"
cat "$P/theme/liquidglass-overrides.css" >> "$NEW/cinnamon/cinnamon.css"
rm -f "$HOME/.cache/mac-dock-fx-debug"
rm -rf "$HOME/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass"
cp -r "$P/extensions/mac-dock-fx@liquid-glass" "$HOME/.local/share/cinnamon/extensions/"
MARK=$(wc -l < "$HOME/.xsession-errors")
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false || true
sleep 12
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "JS ERROR" | grep -v compiz-windows-effect | tail -3 || true
python3 -I -c 'import json, os; d=json.load(open(os.path.expanduser("~/.config/cinnamon/spices/menu@cinnamon.org/0.json"))); print("menu size:", d["popup-width"]["value"], d["popup-height"]["value"])'
python3 -I -c 'import json, os; d=json.load(open(os.path.expanduser("~/.config/cinnamon/spices/BlurCinnamon@klangman/BlurCinnamon@klangman.json"))); print("menu blur:", d["enable-popup-effects"]["value"], d["popup-blurType"]["value"], "new-install", d["new-install"]["value"])'
grep -c "box-shadow: none" "$NEW/cinnamon/cinnamon.css"
echo "STAGE 17 DONE"
