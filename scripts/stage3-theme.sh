#!/bin/bash
# Stage 3: Cinnamon shell theme + window-border theme -> WhiteSur-Dark (already in ~/.themes).
# GTK theme, icons, fonts and button layout are NOT changed. User-level, no sudo.
set -euo pipefail
P="$HOME/liquid-glass-project"; SH="$P/screenshots"; mkdir -p "$SH"
BK="$P/backup/stage3-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
{
  echo "org.cinnamon.theme name $(gsettings get org.cinnamon.theme name)"
  echo "org.cinnamon.desktop.wm.preferences theme $(gsettings get org.cinnamon.desktop.wm.preferences theme)"
} | tee "$BK/previous-themes.txt"

gnome-screenshot -f "$SH/stage3-before.png" 2>/dev/null || echo "(before screenshot failed)"

echo "== Switching themes =="
gsettings set org.cinnamon.theme name 'WhiteSur-Dark'
gsettings set org.cinnamon.desktop.wm.preferences theme 'WhiteSur-Dark'
sleep 5

gnome-screenshot -f "$SH/stage3-after.png" 2>/dev/null || echo "(after screenshot failed)"

echo "== Health check =="
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
echo "shell theme: $(gsettings get org.cinnamon.theme name)"
echo "wm theme:    $(gsettings get org.cinnamon.desktop.wm.preferences theme)"
grep -E 'JS ERROR|theme|Theme|BlurCinnamon' "$HOME/.xsession-errors" | tail -8
echo "Rollback: gsettings set org.cinnamon.theme name 'Mint-Y-Dark-Aqua'; gsettings set org.cinnamon.desktop.wm.preferences theme 'Mint-Y'"
echo "STAGE 3 DONE"
