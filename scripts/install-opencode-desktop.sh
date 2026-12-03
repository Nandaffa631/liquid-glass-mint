#!/bin/bash
# OpenCode Desktop 2.4.2 (official AppImage from opencode.ai), user-level: no sudo.
#   ~/.local/opt/opencode-desktop/OpenCode.AppImage + launcher + icon + opencode:// link handler
set -euo pipefail
P="$HOME/liquid-glass-project"; D="$P/downloads/opencode"
( cd "$D" && sha256sum -c --ignore-missing SHA256SUMS )
APP="$HOME/.local/opt/opencode-desktop/OpenCode.AppImage"
mkdir -p "$(dirname "$APP")" "$HOME/.local/share/applications" "$HOME/.local/share/icons/hicolor/128x128/apps"
install -m 755 "$D/opencode-desktop-linux-x86_64.AppImage" "$APP"
install -m 755 "$P/scripts/with-omniroute" "$HOME/.local/bin/with-omniroute"
cp "$D/desktop-meta/ai.opencode.png" "$HOME/.local/share/icons/hicolor/128x128/apps/ai.opencode.png"
# Upstream launcher passes --no-sandbox; this system allows user namespaces, so keep Chromium's sandbox ON.
# Start OmniRoute on demand instead of at login; see scripts/with-omniroute.
cat > "$HOME/.local/share/applications/ai.opencode.desktop.desktop" <<EOF
[Desktop Entry]
Name=OpenCode
Comment=AI coding agent
Exec=$HOME/.local/bin/with-omniroute $APP %U
TryExec=$APP
Terminal=false
Type=Application
Icon=ai.opencode
StartupWMClass=ai.opencode.desktop
MimeType=x-scheme-handler/opencode;
Categories=Development;
EOF
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true

echo "== test launch (sandbox on) =="
LOG="$P/reports/opencode-desktop-first-run.log"
nohup "$APP" >"$LOG" 2>&1 &
sleep 20
if xwininfo -root -tree 2>/dev/null | grep -qi '"ai.opencode'; then
  echo "window: open"; xwininfo -root -tree | grep -i '"ai.opencode' | head -2
else
  echo "window: NOT found"; grep -iE "sandbox|error|fatal" "$LOG" | head -10
fi
gnome-screenshot -f "$P/screenshots/opencode-desktop.png" 2>/dev/null || true
echo "OPENCODE DESKTOP DONE"
