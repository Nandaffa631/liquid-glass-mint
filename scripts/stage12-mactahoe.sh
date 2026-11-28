#!/bin/bash
# Stage 12a: install MacTahoe (dark, normal opacity) GTK/Cinnamon/Metacity themes at user level.
# Reviewed: with sassc, glib-compile-resources and xmllint present, the installer's sudo paths
# (dependency install, clock sync) are never reached. Non-root destination: ~/.themes.
set -euo pipefail
P="$HOME/liquid-glass-project"; SRC="$P/downloads/mactahoe"
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
BK="$P/backup/stage12-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
{ for k in "org.cinnamon.desktop.interface gtk-theme" "org.gnome.desktop.interface gtk-theme" \
           "org.cinnamon.desktop.wm.preferences theme" "org.cinnamon.theme name"; do
    echo "$k = $(gsettings get $k)"; done; } > "$BK/settings-before.txt"
cat "$BK/settings-before.txt"
cp -a "$HOME/.themes/LiquidGlass-Dark" "$BK/LiquidGlass-Dark"
ls "$HOME/.themes" > "$BK/themes-before.txt"

( cd "$SRC" && ./install.sh -c dark -o normal 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | grep -vE "^\s*$" | tail -15 )

# the GNOME theme-switcher helper is of no use on Cinnamon
rm -f "$HOME/.local/bin/gnome-theme-switcher" "$HOME/.local/share/applications/org.gnome.GTK4ThemeSwitcher.desktop"

echo "== installed =="
ls -d "$HOME"/.themes/MacTahoe*
ls "$HOME/.themes/MacTahoe-Dark"
echo "Backup: $BK"
echo "MACTAHOE DONE"
