#!/bin/bash
# Replace Pear Desktop with Nuclear 1.56.4 (github.com/nukeop/nuclear, AGPL-3.0).
# Official .deb (sha256 = GitHub release digest), no maintainer scripts; unpacked at user level, no sudo.
# Dependencies (gstreamer1.0-libav, libwebkit2gtk-4.1-0, libgtk-3-0) are already installed.
# Pear's AppImage stays in downloads/pear so it can be reinstalled with scripts/install-pear-replace-soulsync.sh.
set -euo pipefail
P="$HOME/liquid-glass-project"; D="$P/downloads/nuclear"
( cd "$D" && sha256sum -c SHA256SUMS )

echo "== remove Pear Desktop =="
pkill -f "$HOME/.local/opt/pear-desktop/YouTube-Music.AppImage" 2>/dev/null && sleep 2 || true
rm -rf "$HOME/.local/opt/pear-desktop" "$HOME/.config/YouTube Music"
rm -f "$HOME/.local/share/applications/com.github.th-ch.youtube-music.desktop" \
      "$HOME/.local/share/icons/hicolor/512x512/apps/youtube-music.png"

echo "== install Nuclear =="
STAGE="$(mktemp -d)"; dpkg-deb -x "$D/Nuclear_1.56.4_amd64.deb" "$STAGE"
mkdir -p "$HOME/.local/opt/nuclear" "$HOME/.local/bin" "$HOME/.local/share/applications" "$HOME/.local/share/icons/hicolor/512x512/apps"
install -m 755 "$STAGE/usr/bin/nuclear-music-player" "$HOME/.local/opt/nuclear/nuclear-music-player"
cp "$STAGE/usr/share/icons/hicolor/512x512/apps/nuclear-music-player.png" "$HOME/.local/share/icons/hicolor/512x512/apps/"
sed -e "s|^Exec=.*|Exec=$HOME/.local/opt/nuclear/nuclear-music-player|" \
    -e "/^Exec=/a TryExec=$HOME/.local/opt/nuclear/nuclear-music-player" \
    "$STAGE/usr/share/applications/Nuclear.desktop" > "$HOME/.local/share/applications/Nuclear.desktop"
ln -sf "$HOME/.local/opt/nuclear/nuclear-music-player" "$HOME/.local/bin/nuclear-music-player"
rm -rf "$STAGE"
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true
cat "$HOME/.local/share/applications/Nuclear.desktop"

echo "== test launch =="
nohup "$HOME/.local/opt/nuclear/nuclear-music-player" >"$P/reports/nuclear-first-run.log" 2>&1 &
sleep 15
xwininfo -root -tree 2>/dev/null | grep -i 'nuclear' | head -3 || echo "no window found"
grep -iE "error|panic|fatal" "$P/reports/nuclear-first-run.log" | head -5 || true
gnome-screenshot -f "$P/screenshots/nuclear-first-run.png" 2>/dev/null || true
echo "NUCLEAR DONE"
