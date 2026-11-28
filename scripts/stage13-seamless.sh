#!/bin/bash
# Stage 13: one seamless Liquid Glass shell.
#  - top bar becomes a floating, centred glass pill (same dock extension and same glass/rim/shadow as the dock)
#  - Mac Dock FX 1.4 reserves the row under the pill so maximized windows stay below it
#  - menus (incl. Control Center), OSD, notifications, tooltips: same translucent glass + light rim
#  - Blur Cinnamon: menus use the same Liquid Glass effect as panels
set -euo pipefail
P="$HOME/liquid-glass-project"
BK="$P/backup/stage13-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
DOCK="$HOME/.local/share/cinnamon/extensions/centered-cinnamon-dock@mostlynick3/6.4/extension.js"
DOCKCFG="$HOME/.config/cinnamon/spices/centered-cinnamon-dock@mostlynick3/centered-cinnamon-dock@mostlynick3.json"
BLUR="$HOME/.config/cinnamon/spices/BlurCinnamon@klangman/BlurCinnamon@klangman.json"
cp -a "$DOCK" "$BK/dock-extension.js"; cp -a "$DOCKCFG" "$BK/"; cp -a "$BLUR" "$BK/"
cp -a "$HOME/.themes/LiquidGlass-Dark" "$BK/LiquidGlass-Dark"
cp -a "$HOME/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass" "$BK/mac-dock-fx"
xprop -root _NET_WORKAREA > "$BK/workarea-before.txt" 2>/dev/null || true

echo "== dock extension: pill radius per edge =="
python3 -I - "$DOCK" <<'EOF'
import sys
p = sys.argv[1]; s = open(p).read()
old = "'border-radius: 18px;'"
n = s.count(old)
assert n == 4, n
s = s.replace(old, "'border-radius: ' + (state.location === \"top\" ? 14 : 18) + 'px;' /* liquid-glass patch */")
open(p, "w").write(s); print("patched x%d" % n)
EOF
cp -a "$DOCK" "$P/extensions/centered-cinnamon-dock-patched.js"

echo "== dock settings: enable the top panel as a floating pill =="
python3 -I - "$DOCKCFG" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
ps = d["panel-settings"]["value"]
ps["monitor0_top"] = {
    "enabled": True, "transparency": 45, "heightOffset": -4,   # 4 px below the screen edge
    "autoHide": False, "hideOnFullscreen": False, "showOnNoFocus": False,
    "hoverPixels": 6, "hideDelay": 800, "animationTime": 250,
    "noWindowShift": True,            # its strut is replaced by Mac Dock FX's reserve row
    "zoomEnabled": False, "zoomFactor": 1.25,
    "showIndicator": False, "indicatorColor": "rgba(220, 220, 230, 1.0)", "minWidth": 50,
}
json.dump(d, open(p, "w"), indent=4)
print("monitor0_top:", ps["monitor0_top"])
EOF

echo "== Blur Cinnamon: menus use Liquid Glass too =="
python3 -I - "$BLUR" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
for k, v in {"popup-blurType": 10, "popup-radius": 8}.items():
    print(f"  {k}: {d[k]['value']} -> {v}"); d[k]["value"] = v
json.dump(d, open(p, "w"), indent=4)
EOF

echo "== theme + Mac Dock FX =="
NEW="$HOME/.themes/LiquidGlass-Dark"
rm -rf "$NEW/cinnamon"; cp -a "$HOME/.themes/MacTahoe-Dark/cinnamon" "$NEW/cinnamon"
cat "$P/theme/liquidglass-overrides.css" >> "$NEW/cinnamon/cinnamon.css"
rm -rf "$HOME/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass"
cp -r "$P/extensions/mac-dock-fx@liquid-glass" "$HOME/.local/share/cinnamon/extensions/"

MARK=$(wc -l < "$HOME/.xsession-errors")
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false || true
sleep 12
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "JS ERROR" | tail -5 || true
echo "workarea before: $(cat "$BK/workarea-before.txt")"
echo "workarea after : $(xprop -root _NET_WORKAREA)"
gnome-screenshot -f "$P/screenshots/stage13-desktop.png" 2>/dev/null || true
python3 -I "$P/scripts/test-super-space.py" "$P/screenshots/stage13-menu.png" || true
echo "Backup: $BK"
echo "STAGE 13 DONE"
