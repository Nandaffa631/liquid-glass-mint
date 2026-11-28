#!/bin/bash
# Stage 6: Rounded Corners 1.0.2 (official Spices zip, reviewed). User-level, no sudo.
set -euo pipefail
P="$HOME/liquid-glass-project"
UUID="RoundedCorners@klangman"
EXT="$HOME/.local/share/cinnamon/extensions"
SRC="/tmp/claude-1000/rcorners"
BK="$P/backup/stage6-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
VRAM() { awk '{print int($1/1048576)}' /sys/class/drm/card1/device/mem_info_vram_used; }

echo "== Backup =="
gsettings get org.cinnamon enabled-extensions | tee "$BK/enabled-extensions.txt"
echo "default terminal: $(gsettings get org.cinnamon.desktop.default-applications.terminal exec)"
echo "VRAM before: $(VRAM) MiB" | tee "$BK/vram-before.txt"

echo "== Install files =="
cp -a "$SRC/rc.zip" "$P/downloads/$UUID-1.0.2.zip"
[ -e "$EXT/$UUID" ] && mv "$EXT/$UUID" "$BK/$UUID-previous"
cp -a "$SRC/x/$UUID" "$EXT/$UUID"
python3 -I "$P/scripts/rounded-settings.py"

echo "== Enable (added after the others) =="
gsettings set org.cinnamon enabled-extensions "['BlurCinnamon@klangman', 'centered-cinnamon-dock@mostlynick3', 'compiz-windows-effect@hermes83.github.com', '$UUID']"
sleep 6

echo "== Health check =="
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
echo "extensions: $(gsettings get org.cinnamon enabled-extensions)"
grep -E "JS ERROR|Trace|$UUID" "$HOME/.xsession-errors" | tail -6
echo "VRAM after: $(VRAM) MiB"
gnome-screenshot -f "$P/screenshots/stage6-after.png" 2>/dev/null || true
echo "Backup: $BK"
echo "Rollback: gsettings set org.cinnamon enabled-extensions \"['BlurCinnamon@klangman', 'centered-cinnamon-dock@mostlynick3', 'compiz-windows-effect@hermes83.github.com']\""
echo "STAGE 6 DONE"
