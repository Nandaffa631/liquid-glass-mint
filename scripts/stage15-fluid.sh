#!/bin/bash
# Stage 15: fluid shell.
#  - main menu (Super key) animation on (it was off)
#  - Mac Dock FX 1.5: every menu pops out of its button (scale 0.9 -> 1, ease-out-quint) and shrinks a
#    little when closing; top-bar applets grow on hover and dip when pressed, like the dock
#  - Super+D (show desktop) is already bound; checked here
set -euo pipefail
P="$HOME/liquid-glass-project"
BK="$P/backup/stage15-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
MENU="$HOME/.config/cinnamon/spices/menu@cinnamon.org/0.json"
cp -a "$MENU" "$BK/"; cp -a "$HOME/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass" "$BK/mac-dock-fx"
python3 -I - "$MENU" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
print("menu enable-animation:", d["enable-animation"]["value"], "-> True")
d["enable-animation"]["value"] = True
json.dump(d, open(p, "w"), indent=4)
EOF
echo "show-desktop keys: $(gsettings get org.cinnamon.desktop.keybindings.wm show-desktop)"
echo "menu effects: $(gsettings get org.cinnamon desktop-effects-on-menus)"
rm -rf "$HOME/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass"
cp -r "$P/extensions/mac-dock-fx@liquid-glass" "$HOME/.local/share/cinnamon/extensions/"
MARK=$(wc -l < "$HOME/.xsession-errors")
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false || true
sleep 12
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "JS ERROR|mac-dock-fx" | tail -6 || true
echo "Backup: $BK"
echo "STAGE 15 DONE"
