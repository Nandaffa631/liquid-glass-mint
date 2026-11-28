#!/bin/bash
# Stage 12d: dock polish after the first on-screen check of 12c.
#  - theme: also clear MacTahoe's ':active:hover' tile
#  - dock icons 48 -> 38 px so the running dots sit below the icons (panel-zone-icon-sizes, panel 1 centre)
#  - Mac Dock FX: dock labels centred above the (magnified) icon; dots 1 px lower
set -euo pipefail
P="$HOME/liquid-glass-project"
BK="$P/backup/stage12d-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
gsettings get org.cinnamon panel-zone-icon-sizes > "$BK/panel-zone-icon-sizes.txt"

NEW="$HOME/.themes/LiquidGlass-Dark"
rm -rf "$NEW/cinnamon"; cp -a "$HOME/.themes/MacTahoe-Dark/cinnamon" "$NEW/cinnamon"
cat "$P/theme/liquidglass-overrides.css" >> "$NEW/cinnamon/cinnamon.css"

cur="$(gsettings get org.cinnamon panel-zone-icon-sizes)"
new="$(python3 -I -c '
import json, sys
v = json.loads(sys.argv[1].strip("'"'"'"))
for z in v:
    if z.get("panelId") == 1: z["center"] = 38
print(json.dumps(v, separators=(",", ":")))' "$cur")"
gsettings set org.cinnamon panel-zone-icon-sizes "$new"
echo "icon sizes: $cur -> $(gsettings get org.cinnamon panel-zone-icon-sizes)"

rm -rf "$HOME/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass"
cp -r "$P/extensions/mac-dock-fx@liquid-glass" "$HOME/.local/share/cinnamon/extensions/"
MARK=$(wc -l < "$HOME/.xsession-errors")
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false || true
sleep 10
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "JS ERROR" | tail -5 || true
gnome-screenshot -f "$P/screenshots/stage12d-desktop.png" 2>/dev/null || true
python3 -I "$P/scripts/test-dock-hover.py" 650 745 2.5 "$P/screenshots/stage12d-hover" || true
echo "Backup: $BK"
echo "STAGE 12d DONE"
