#!/bin/bash
# Stage 10: macOS polish (user-level only)
#  1. window buttons on the LEFT in macOS order: close, minimize, maximize (traffic lights)
#  2. macOS-style cursor (WhiteSur-cursors, reviewed copy in downloads/whitesur-cursors)
#  3. Super+Space opens the app menu with search focused ("Spotlight"), freed from input-source switching
set -euo pipefail
P="$HOME/liquid-glass-project"
BK="$P/backup/stage10-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
MENU="$HOME/.config/cinnamon/spices/menu@cinnamon.org/0.json"
{
  for k in "org.cinnamon.desktop.wm.preferences button-layout" "org.gnome.desktop.wm.preferences button-layout" \
           "org.cinnamon.desktop.interface cursor-theme" "org.gnome.desktop.interface cursor-theme" \
           "org.cinnamon.desktop.keybindings.wm switch-input-source" "org.cinnamon.desktop.keybindings.wm switch-input-source-backward"; do
    echo "$k = $(gsettings get $k)"
  done
} > "$BK/settings-before.txt"
cp -a "$MENU" "$BK/"
cat "$BK/settings-before.txt"

# 1. traffic lights on the left
gsettings set org.cinnamon.desktop.wm.preferences button-layout 'close,minimize,maximize:'
gsettings set org.gnome.desktop.wm.preferences button-layout 'close,minimize,maximize:'

# 2. cursor
mkdir -p "$HOME/.local/share/icons"
rm -rf "$HOME/.local/share/icons/WhiteSur-cursors"
cp -a "$P/downloads/whitesur-cursors/dist" "$HOME/.local/share/icons/WhiteSur-cursors"
gsettings set org.cinnamon.desktop.interface cursor-theme 'WhiteSur-cursors'
gsettings set org.gnome.desktop.interface cursor-theme 'WhiteSur-cursors'

# 3. Super+Space -> menu (only one keyboard layout is configured, so input switching is not needed)
gsettings set org.cinnamon.desktop.keybindings.wm switch-input-source "['XF86Keyboard']"
gsettings set org.cinnamon.desktop.keybindings.wm switch-input-source-backward "['<Shift>XF86Keyboard']"
python3 -I - "$MENU" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
d["overlay-key"]["value"] = "Super_L::Super_R::<Super>space"
json.dump(d, open(p, "w"), indent=4)
print("menu overlay-key ->", d["overlay-key"]["value"])
EOF
pgrep -x ibus-daemon >/dev/null && echo "NOTE: ibus-daemon is running (its own trigger is also <Super>space)" || echo "ibus-daemon not running"

echo; echo "== after =="
for k in "org.cinnamon.desktop.wm.preferences button-layout" "org.cinnamon.desktop.interface cursor-theme" "org.cinnamon.desktop.keybindings.wm switch-input-source"; do
  echo "$k = $(gsettings get $k)"; done

dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false || true
sleep 10
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
gnome-screenshot -f "$P/screenshots/stage10.png" 2>/dev/null || true
echo "Backup: $BK"
echo "STAGE 10 DONE"
