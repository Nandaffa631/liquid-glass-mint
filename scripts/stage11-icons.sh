#!/bin/bash
# Stage 11: WhiteSur icon theme (macOS-style), user-level.
# Upstream install.sh was reviewed: it only copies its own files into ~/.local/share/icons/WhiteSur{,-light,-dark},
# recolours those copies with sed, makes symlinks and runs gtk-update-icon-cache. Run as the normal user.
set -euo pipefail
P="$HOME/liquid-glass-project"; SRC="$P/downloads/whitesur-icons"
BK="$P/backup/stage11-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
{ echo "org.cinnamon.desktop.interface icon-theme = $(gsettings get org.cinnamon.desktop.interface icon-theme)"
  echo "org.gnome.desktop.interface icon-theme = $(gsettings get org.gnome.desktop.interface icon-theme)"; } > "$BK/settings-before.txt"
cat "$BK/settings-before.txt"

[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
bash "$SRC/install.sh" -d "$HOME/.local/share/icons" 2>&1 | tail -5

# WhiteSur falls back to 'breeze' (not installed here). Fall back to Mint's own themes instead, so apps
# WhiteSur has no icon for keep a proper icon rather than a generic one.
for t in WhiteSur WhiteSur-dark WhiteSur-light; do
  sed -i 's/^Inherits=.*/Inherits=Mint-Y,Adwaita,hicolor/' "$HOME/.local/share/icons/$t/index.theme"
  gtk-update-icon-cache -f -q "$HOME/.local/share/icons/$t" || true
done
grep -H '^Inherits' "$HOME/.local/share/icons/WhiteSur-dark/index.theme"

gsettings set org.cinnamon.desktop.interface icon-theme 'WhiteSur-dark'
gsettings set org.gnome.desktop.interface icon-theme 'WhiteSur-dark'
echo "icon theme now: $(gsettings get org.cinnamon.desktop.interface icon-theme)"
du -sh "$HOME/.local/share/icons/WhiteSur" "$HOME/.local/share/icons/WhiteSur-dark" "$HOME/.local/share/icons/WhiteSur-light"

dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false || true
sleep 10
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
gnome-screenshot -f "$P/screenshots/stage11.png" 2>/dev/null || true
python3 -I "$P/scripts/test-super-space.py" "$P/screenshots/stage11-menu.png" || true
echo "Backup: $BK"
echo "STAGE 11 DONE"
