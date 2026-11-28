#!/bin/bash
# Stage 28: menu logo (no more 3x3 grid), Tahoe-style widgets, lock-screen cover frame (already installed),
# glass-preset switcher; screenshots of the classic and the ziuus-style glass over a busy test wallpaper.
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"; S="$P/screenshots"; UUID="glass-widgets@liquid-glass"
BK="$P/backup/stage28-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
cp -a "$HOME/.config/cinnamon/spices/BlurCinnamon@klangman/BlurCinnamon@klangman.json" "$BK/"
cp -a "$HOME/.config/cinnamon/spices/menu@cinnamon.org/0.json" "$BK/menu-0.json"
cp -a "$HOME/.local/share/cinnamon/desklets/$UUID" "$BK/desklet"
cp -a "$HOME/.themes/LiquidGlass-Dark/cinnamon/cinnamon.css" "$BK/LiquidGlass-Dark.css"
echo "enabled-desklets $(gsettings get org.cinnamon enabled-desklets)" > "$BK/gsettings.txt"
echo "backup: $BK"

echo "== logo"
mkdir -p "$HOME/.local/share/icons/hicolor/scalable/apps"
install -m 644 "$P/theme/icons/liquid-glass-logo-symbolic.svg" "$HOME/.local/share/icons/hicolor/scalable/apps/"
gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" >/dev/null 2>&1 || true
python3 -I - "$HOME/.config/cinnamon/spices/menu@cinnamon.org/0.json" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
d["menu-icon"]["value"] = "liquid-glass-logo-symbolic"
d["menu-custom"]["value"] = True
json.dump(d, open(p, "w"), indent=4)
print("  menu-icon -> liquid-glass-logo-symbolic")
EOF

echo "== widgets, themes, preset tool"
rm -rf "$HOME/.local/share/cinnamon/desklets/$UUID"; cp -r "$P/desklets/$UUID" "$HOME/.local/share/cinnamon/desklets/"
for M in Dark Light; do
    NEW="$HOME/.themes/LiquidGlass-$M"
    rm -rf "$NEW/cinnamon"; cp -a "$HOME/.themes/MacTahoe-$M/cinnamon" "$NEW/cinnamon"
    cat "$P/theme/liquidglass-overrides.css" >> "$NEW/cinnamon/cinnamon.css"
    if [ "$M" = Light ]; then cat "$P/theme/liquidglass-overrides-light.css" >> "$NEW/cinnamon/cinnamon.css"; fi
done
install -m 755 "$P/scripts/glass-preset" "$HOME/.local/bin/glass-preset"
X=1040
gsettings set org.cinnamon enabled-desklets "['$UUID:1:$X:48', '$UUID:2:$X:165', '$UUID:3:$X:375', '$UUID:4:$X:593']"

MARK=$(wc -l < "$HOME/.xsession-errors")
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 14
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "JS ERROR|glass-widgets" | grep -v compiz | tail -5 || true

echo "== comparison over a busy test wallpaper (restored afterwards)"
ORIG="$(gsettings get org.cinnamon.desktop.background picture-uri)"
gsettings set org.cinnamon.desktop.background picture-uri "'file:///usr/share/backgrounds/linuxmint-wallpapers/jleung_confetti.jpg'"
sleep 3
shoot() {
python3 -I - "$1" <<'EOF'
import subprocess, sys, time
from Xlib import display, X, XK
from Xlib.ext import xtest
d = display.Display()
def key(n, down): xtest.fake_input(d, X.KeyPress if down else X.KeyRelease, d.keysym_to_keycode(XK.string_to_keysym(n))); d.sync()
def superd(): key('Super_L', True); key('d', True); key('d', False); key('Super_L', False)
superd(); time.sleep(1.6)
subprocess.run(['gnome-screenshot', '-f', sys.argv[1]], stderr=subprocess.DEVNULL)
superd(); time.sleep(0.5)
EOF
}
"$HOME/.local/bin/glass-preset" classic; sleep 2; shoot "$S/stage28-classic.png"
"$HOME/.local/bin/glass-preset" ziuus;   sleep 2; shoot "$S/stage28-ziuus.png"
gsettings set org.cinnamon.desktop.background picture-uri "$ORIG"
echo "wallpaper restored: $(gsettings get org.cinnamon.desktop.background picture-uri)"
"$HOME/.local/bin/glass-preset" status
echo "STAGE28 DONE"
