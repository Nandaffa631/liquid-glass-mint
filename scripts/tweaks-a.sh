#!/bin/bash
# Tweaks requested after Stage 4:
#  1. wobbly windows back on   2. rounded dock highlight (theme copy)   3. menu logo
# User-level, no sudo. WhiteSur-Dark itself is not modified.
set -euo pipefail
P="$HOME/liquid-glass-project"
BK="$P/backup/tweaks-a-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
MENU="$HOME/.config/cinnamon/spices/menu@cinnamon.org/0.json"
NEW="$HOME/.themes/LiquidGlass-Dark"

echo "== Backup =="
cp -a "$MENU" "$BK/menu-0.json"
{ echo "enabled-extensions $(gsettings get org.cinnamon enabled-extensions)"
  echo "theme $(gsettings get org.cinnamon.theme name)"; } | tee "$BK/previous.txt"

echo "== 1. Wobbly windows back on =="
gsettings set org.cinnamon enabled-extensions "['BlurCinnamon@klangman', 'centered-cinnamon-dock@mostlynick3', 'compiz-windows-effect@hermes83.github.com']"

echo "== 2. Build LiquidGlass-Dark shell theme (copy of WhiteSur-Dark + overrides) =="
if [ -e "$NEW" ]; then mv "$NEW" "$BK/LiquidGlass-Dark-previous"; fi
mkdir -p "$NEW"
cp -a "$HOME/.themes/WhiteSur-Dark/cinnamon" "$NEW/cinnamon"
cat "$P/theme/liquidglass-overrides.css" >> "$NEW/cinnamon/cinnamon.css"
cat > "$NEW/index.theme" <<'EOF'
[Desktop Entry]
Type=X-GNOME-Metatheme
Name=LiquidGlass-Dark
Comment=Cinnamon shell theme: WhiteSur-Dark plus Liquid Glass dock overrides (liquid-glass-project)
Encoding=UTF-8
EOF
echo "theme built: $NEW"

echo "== 3. Menu logo -> app grid icon =="
python3 -I - "$MENU" <<'PY'
import json, sys
f = sys.argv[1]; d = json.load(open(f))
print("  menu-icon:", d["menu-icon"]["value"], "-> view-app-grid-symbolic")
d["menu-custom"]["value"] = True
d["menu-icon"]["value"] = "view-app-grid-symbolic"
open(f + ".tmp", "w").write(json.dumps(d, indent=4))
import os; os.replace(f + ".tmp", f)
PY

gsettings set org.cinnamon.theme name 'LiquidGlass-Dark'
echo "== Restart Cinnamon so the menu picks up its new icon (windows stay open) =="
sleep 1
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false
sleep 10

echo "== Health check =="
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
echo "extensions: $(gsettings get org.cinnamon enabled-extensions)"
echo "theme: $(gsettings get org.cinnamon.theme name)"
grep -E "JS ERROR|Trace|LiquidGlass|compiz|Loaded extension" "$HOME/.xsession-errors" | tail -8
gnome-screenshot -f "$P/screenshots/tweaks-a-after.png" 2>/dev/null || true
echo "Backup: $BK"
echo "TWEAKS DONE"
