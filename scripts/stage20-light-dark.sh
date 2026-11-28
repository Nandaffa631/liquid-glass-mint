#!/bin/bash
# Stage 20: light/dark glass, Control Center Mic/Appearance/Wallpaper tiles, glass Alt+Tab.
# Backup first; user level only; never run as root.
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"
BK="$P/backup/stage20-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK"
cp -a "$HOME/.themes/LiquidGlass-Dark" "$BK/"
cp -a "$HOME/.local/share/cinnamon/applets/control-center@liquid-glass" "$BK/"
cp -a "$HOME/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass" "$BK/"
cp -a "$HOME/.config/cinnamon/spices/BlurCinnamon@klangman/BlurCinnamon@klangman.json" "$BK/"
for k in alttab-switcher-style; do echo "org.cinnamon $k $(gsettings get org.cinnamon $k)"; done > "$BK/gsettings.txt"
echo "backup: $BK"

echo "== themes =="
build() {   # $1 = Dark|Light
    local NEW="$HOME/.themes/LiquidGlass-$1"
    mkdir -p "$NEW"
    rm -rf "$NEW/cinnamon"; cp -a "$HOME/.themes/MacTahoe-$1/cinnamon" "$NEW/cinnamon"
    cat "$P/theme/liquidglass-overrides.css" >> "$NEW/cinnamon/cinnamon.css"
    [ "$1" = Light ] && cat "$P/theme/liquidglass-overrides-light.css" >> "$NEW/cinnamon/cinnamon.css"
    local icons=WhiteSur-dark; [ "$1" = Light ] && icons=WhiteSur
    cat > "$NEW/index.theme" <<EOF
[Desktop Entry]
Type=X-GNOME-Metatheme
Name=LiquidGlass-$1
Comment=MacTahoe-$1 Cinnamon theme + liquid-glass-project overrides
Encoding=UTF-8

[X-GNOME-Metatheme]
GtkTheme=MacTahoe-$1
MetacityTheme=MacTahoe-$1
IconTheme=$icons
CursorTheme=WhiteSur-cursors
ButtonLayout=close,minimize,maximize:
EOF
    echo "built $NEW"
}
build Dark; build Light

echo "== applet, extension, script =="
rm -rf "$HOME/.local/share/cinnamon/applets/control-center@liquid-glass"
cp -r "$P/applets/control-center@liquid-glass" "$HOME/.local/share/cinnamon/applets/"
rm -rf "$HOME/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass"
cp -r "$P/extensions/mac-dock-fx@liquid-glass" "$HOME/.local/share/cinnamon/extensions/"
install -m 755 "$P/scripts/glass-appearance" "$HOME/.local/bin/glass-appearance"
gsettings set org.cinnamon alttab-switcher-style 'icons'
echo "alttab: $(gsettings get org.cinnamon alttab-switcher-style)"

MARK=$(wc -l < "$HOME/.xsession-errors")
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 12
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"

CC_X=${CC_X:-853}; CC_Y=${CC_Y:-16}
echo "== dark =="
python3 -I "$P/scripts/test-appearance.py" "$P/screenshots/stage20-dark" "$CC_X" "$CC_Y" 2>&1 | grep -v "BadRRMode\|X protocol\|class 'Xlib"
echo "== light =="
"$HOME/.local/bin/glass-appearance" light; sleep 4
python3 -I "$P/scripts/test-appearance.py" "$P/screenshots/stage20-light" "$CC_X" "$CC_Y" 2>&1 | grep -v "BadRRMode\|X protocol\|class 'Xlib"
echo "== back to dark =="
"$HOME/.local/bin/glass-appearance" dark; sleep 4
gnome-screenshot -f "$P/screenshots/stage20-dark-again.png" 2>/dev/null || true
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "JS ERROR|control-center|mac-dock-fx" | grep -v compiz | tail -5 || true
echo "STAGE20 DONE"
