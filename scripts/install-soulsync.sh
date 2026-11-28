#!/bin/bash
# Install SoulSync 5.1.1 (official GitHub release .deb, reviewed) at USER level, without sudo:
# the package is unpacked, not installed with dpkg, so none of its scripts run as root.
#   app:      ~/.local/opt/SoulSync
#   launcher: ~/.local/share/applications/soulsync.desktop, icon in ~/.local/share/icons, ~/.local/bin/soulsync
# Uninstall: see CHANGELOG "SoulSync".
set -euo pipefail
P="$HOME/liquid-glass-project"; D="$P/downloads/soulsync"
DEB="$D/SoulSync_5.1.1.deb"
( cd "$D" && sha256sum -c SHA256SUMS )

# Chromium's sandbox needs unprivileged user namespaces when chrome-sandbox is not setuid root.
if [ "$(cat /proc/sys/kernel/apparmor_restrict_unprivileged_userns 2>/dev/null || echo 0)" != "0" ]; then
  echo "ABORT: user namespaces are restricted; a user-level Electron app cannot sandbox itself here."; exit 1; fi
unshare --user true && echo "user namespaces: OK"

STAGE="$(mktemp -d)"
dpkg-deb -x "$DEB" "$STAGE"
mkdir -p "$HOME/.local/opt" "$HOME/.local/share/applications" "$HOME/.local/share/icons/hicolor/scalable/apps" "$HOME/.local/bin"
rm -rf "$HOME/.local/opt/SoulSync"
mv "$STAGE/opt/SoulSync" "$HOME/.local/opt/SoulSync"
chmod 0755 "$HOME/.local/opt/SoulSync/chrome-sandbox"     # never setuid
cp "$STAGE/usr/share/icons/hicolor/scalable/apps/soulsync.svg" "$HOME/.local/share/icons/hicolor/scalable/apps/"
sed -e "s|^Exec=.*|Exec=$HOME/.local/opt/SoulSync/soulsync %U|" \
    -e "/^Exec=/a TryExec=$HOME/.local/opt/SoulSync/soulsync" \
    -e "s|^StartupWMClass=.*|StartupWMClass=soulsync|" \
    "$STAGE/usr/share/applications/soulsync.desktop" > "$HOME/.local/share/applications/soulsync.desktop"
ln -sf "$HOME/.local/opt/SoulSync/soulsync" "$HOME/.local/bin/soulsync"
rm -rf "$STAGE"
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true
cat "$HOME/.local/share/applications/soulsync.desktop"
echo "installed: $(du -sh "$HOME/.local/opt/SoulSync" | cut -f1)"

echo "== test launch =="
nohup "$HOME/.local/opt/SoulSync/soulsync" >"$P/reports/soulsync-first-run.log" 2>&1 &
sleep 15
if pgrep -f "$HOME/.local/opt/SoulSync/soulsync" >/dev/null; then echo "SoulSync process: running"; else echo "SoulSync process: NOT running"; fi
xwininfo -root -tree 2>/dev/null | grep -i '"soulsync' | head -3 || true
echo "-- first-run log (errors only) --"; grep -iE "error|fatal|sandbox" "$P/reports/soulsync-first-run.log" | head -10 || true
gnome-screenshot -f "$P/screenshots/soulsync-first-run.png" 2>/dev/null || true
echo "SOULSYNC DONE"
