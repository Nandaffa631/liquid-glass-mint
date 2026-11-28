#!/bin/bash
# Stage 29: menu logo -> "Big Brother is watching you" eye (liquid-glass-eye-symbolic).
# The old glass-drop icon stays installed, so rollback is one setting.
# Rollback: cp "$BK/menu-0.json" ~/.config/cinnamon/spices/menu@cinnamon.org/0.json, then
#   gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.ReloadXlet menu@cinnamon.org APPLET
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"
M="$HOME/.config/cinnamon/spices/menu@cinnamon.org/0.json"
BK="$P/backup/stage29-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK"
cp -p "$M" "$BK/menu-0.json"
echo "backup: $BK"

install -m 644 "$P/theme/icons/liquid-glass-eye-symbolic.svg" "$HOME/.local/share/icons/hicolor/scalable/apps/"
gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" >/dev/null 2>&1 || true

python3 -I - "$M" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
print("  menu-icon was", d["menu-icon"]["value"])
d["menu-icon"]["value"] = "liquid-glass-eye-symbolic"
d["menu-custom"]["value"] = True
json.dump(d, open(p, "w"), indent=4)
print("  menu-icon -> liquid-glass-eye-symbolic")
EOF
# The applet does not pick up the edited file by itself; reload only the menu applet.
gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon \
  --method org.Cinnamon.ReloadXlet menu@cinnamon.org APPLET >/dev/null
echo STAGE29-OK
