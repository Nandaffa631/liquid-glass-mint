#!/bin/bash
# Replace SoulSync with Pear Desktop 3.12.1 (YouTube Music desktop app, github.com/pear-devs/pear-desktop, MIT).
# AppImage verified against the release's latest-linux.yml SHA-512. User-level, no sudo.
# SoulSync's .deb stays in downloads/soulsync so it can be reinstalled with scripts/install-soulsync.sh.
set -euo pipefail
P="$HOME/liquid-glass-project"; D="$P/downloads/pear"

echo "== remove SoulSync =="
pkill -f "$HOME/.local/opt/SoulSync/soulsync" 2>/dev/null && sleep 2 || true
rm -rf "$HOME/.local/opt/SoulSync" "$HOME/.config/SoulSync"
rm -f "$HOME/.local/share/applications/soulsync.desktop" "$HOME/.local/bin/soulsync" \
      "$HOME/.local/share/icons/hicolor/scalable/apps/soulsync.svg"
ls "$HOME/.local/opt"

echo; echo "== install Pear Desktop =="
APP="$HOME/.local/opt/pear-desktop/YouTube-Music.AppImage"
mkdir -p "$(dirname "$APP")" "$HOME/.local/share/icons/hicolor/512x512/apps" "$HOME/.local/share/applications"
install -m 755 "$D/YouTube-Music-3.12.1.AppImage" "$APP"
cp "$D/desktop-meta/youtube-music.png" "$HOME/.local/share/icons/hicolor/512x512/apps/youtube-music.png"
# Upstream launcher adds --no-sandbox; user namespaces are allowed here, so keep Chromium's sandbox on.
cat > "$HOME/.local/share/applications/com.github.th-ch.youtube-music.desktop" <<EOF
[Desktop Entry]
Name=YouTube Music
GenericName=Pear Desktop music player
Comment=YouTube Music Desktop App bundled with custom plugins (Pear)
Keywords=Pear;Music;YouTube;Songs;
Exec=$APP %U
TryExec=$APP
Terminal=false
Type=Application
Icon=youtube-music
StartupWMClass=com.github.th-ch.youtube-music
Categories=AudioVideo;Audio;
EOF
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true

echo "== test launch =="
nohup "$APP" >"$P/reports/pear-first-run.log" 2>&1 &
sleep 25
xwininfo -root -tree 2>/dev/null | grep -iE '"(youtube|pear|com.github.th-ch)' | head -3 || echo "no window found"
grep -iE "sandbox|fatal|error" "$P/reports/pear-first-run.log" | head -5 || true
gnome-screenshot -f "$P/screenshots/pear-first-run.png" 2>/dev/null || true
echo "PEAR DONE"
