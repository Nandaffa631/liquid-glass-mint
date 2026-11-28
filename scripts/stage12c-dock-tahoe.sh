#!/bin/bash
# Stage 12c: make the dock match the Tahoe / liquid-glass reference.
#  - dock glass: 18 px corners, thin white light rim, softer shadow (patch in the dock's inline style)
#  - no tiles behind icons (theme overrides), running-app dots (Mac Dock FX 1.3), no window-count badges
set -euo pipefail
P="$HOME/liquid-glass-project"
BK="$P/backup/stage12c-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
DOCK="$HOME/.local/share/cinnamon/extensions/centered-cinnamon-dock@mostlynick3/6.4/extension.js"
GWL="$HOME/.config/cinnamon/spices/grouped-window-list@cinnamon.org/2.json"
cp -a "$DOCK" "$BK/dock-extension.js"; cp -a "$GWL" "$BK/grouped-window-list-2.json"
cp -a "$HOME/.themes/LiquidGlass-Dark" "$BK/LiquidGlass-Dark"
cp -a "$HOME/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass" "$BK/mac-dock-fx"

echo "== dock glass style =="
python3 -I - "$DOCK" <<'EOF'
import re, sys
p = sys.argv[1]; s = open(p).read()
n1 = len(re.findall(r"(panel\.actor\.set_style\(\s*)'border-radius: 12px;'", s))
s = re.sub(r"(panel\.actor\.set_style\(\s*)'border-radius: 12px;'", r"\1'border-radius: 18px;'", s)
old = "'box-shadow: 0 4px 12px rgba(0, 0, 0, 0.5);' +"
n2 = s.count(old)
s = s.replace(old, "'border: 1px solid rgba(255, 255, 255, 0.22);' + 'box-shadow: 0 6px 22px rgba(0, 0, 0, 0.35);' + /* liquid-glass patch */")
assert n1 == n2 and n1 in (2, 4), (n1, n2)  # horizontal + vertical branches of applyStyle
open(p, "w").write(s)
print("patched radius x%d, rim+shadow x%d" % (n1, n2))
EOF
cp -a "$DOCK" "$P/extensions/centered-cinnamon-dock-patched.js"

echo "== window-count badges off =="
python3 -I - "$GWL" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
print("enable-window-count-badges:", d["enable-window-count-badges"]["value"], "-> False")
d["enable-window-count-badges"]["value"] = False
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
sleep 10
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "JS ERROR|mac-dock-fx|centered-cinnamon" | tail -6 || true
gnome-screenshot -f "$P/screenshots/stage12c-desktop.png" 2>/dev/null || true
python3 -I "$P/scripts/test-dock-hover.py" 650 741 2 "$P/screenshots/stage12c-hover" || true
echo "Backup: $BK"
echo "STAGE 12c DONE"
