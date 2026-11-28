#!/bin/bash
# Stage 1: disable Compiz windows effect (files kept).
# Stage 2: update Blur Cinnamon 2.6.0 -> 2.7.1 (official Spices zip, reviewed). Old copy kept.
# User-level only. No sudo.
set -euo pipefail
P="$HOME/liquid-glass-project"
EXT="$HOME/.local/share/cinnamon/extensions"
CFG="$HOME/.config/cinnamon/spices/BlurCinnamon@klangman"
SRC="/tmp/claude-1000/blur-271"
TS=$(date +%Y%m%d-%H%M%S)
BK="$P/backup/stage2-$TS"
mkdir -p "$BK" "$P/downloads"

echo "== Save a copy of the reviewed download =="
cp -a "$SRC/blur.zip" "$P/downloads/BlurCinnamon@klangman-2.7.1.zip"
sha256sum "$P/downloads/BlurCinnamon@klangman-2.7.1.zip"

echo "== Back up current extension list and Blur settings =="
gsettings get org.cinnamon enabled-extensions | tee "$BK/enabled-extensions.txt"
cp -a "$CFG" "$BK/blur-settings-2.6.0"

echo "== Stage 1+2: disable extensions while files are swapped =="
gsettings set org.cinnamon enabled-extensions "[]"
sleep 2

echo "== Replace Blur Cinnamon 2.6.0 with 2.7.1 (old copy moved to backup) =="
mv "$EXT/BlurCinnamon@klangman" "$BK/BlurCinnamon@klangman-2.6.0"
cp -a "$SRC/x/BlurCinnamon@klangman" "$EXT/BlurCinnamon@klangman"
grep '"version"' "$EXT/BlurCinnamon@klangman/metadata.json"

echo "== Re-enable Blur Cinnamon only (Compiz windows effect stays off; its files are kept) =="
gsettings set org.cinnamon enabled-extensions "['BlurCinnamon@klangman']"

echo "== Restart Cinnamon so the new code loads cleanly (your windows stay open) =="
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false
sleep 10

echo "== Health check =="
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
echo "extensions: $(gsettings get org.cinnamon enabled-extensions)"
grep -iE 'blur|error' "$HOME/.xsession-errors" 2>/dev/null | tail -15 || true
echo "Backup of this stage: $BK"
echo "STAGE 1-2 DONE"
