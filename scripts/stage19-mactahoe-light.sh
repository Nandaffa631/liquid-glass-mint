#!/bin/bash
# Stage 19a: also build MacTahoe Light (normal opacity), user level, same reviewed installer as stage 12.
set -euo pipefail
P="$HOME/liquid-glass-project"
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
( cd "$P/downloads/mactahoe" && ./install.sh -c light -o normal 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | grep -vE "^\s*$" | tail -6 )
rm -f "$HOME/.local/bin/gnome-theme-switcher" "$HOME/.local/share/applications/org.gnome.GTK4ThemeSwitcher.desktop"
ls -d "$HOME"/.themes/MacTahoe-*
ls "$HOME/.themes/MacTahoe-Light"
echo "LIGHT DONE"
