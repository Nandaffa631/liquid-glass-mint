#!/bin/bash
# Retry after the Flathub runtime timed out on mobile tethering:
#  1. remove the half-downloaded USER flatpak runtimes + user flathub remote (created by the first attempt; user flatpak was empty before)
#  2. LocalSend 1.19.0 official .deb (sha256 from GitHub release), unpacked at user level, no sudo
#  3. opencode CLI 1.18.4 -> OpenCode 2 with the reviewed installer
set -euo pipefail
P="$HOME/liquid-glass-project"
BK="$P/backup/apps-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"

echo "== 1. clean up partial user flatpak =="
flatpak uninstall --user --all -y --noninteractive 2>&1 | tail -2 || true
flatpak remote-delete --user --force flathub 2>/dev/null || true
flatpak list --user; du -sh "$HOME/.local/share/flatpak" 2>/dev/null || true

echo; echo "== 2. LocalSend =="
D="$P/downloads/localsend"; ( cd "$D" && sha256sum -c SHA256SUMS )
STAGE="$(mktemp -d)"; dpkg-deb -x "$D/LocalSend-1.19.0-linux-x86-64.deb" "$STAGE"
mkdir -p "$HOME/.local/opt" "$HOME/.local/bin" "$HOME/.local/share/applications"
rm -rf "$HOME/.local/opt/localsend_app"
mv "$STAGE/opt/localsend_app" "$HOME/.local/opt/localsend_app"
for s in 128x128 256x256 512x512; do
  [ -f "$STAGE/usr/share/icons/hicolor/$s/apps/localsend_app.png" ] || continue
  mkdir -p "$HOME/.local/share/icons/hicolor/$s/apps"
  cp "$STAGE/usr/share/icons/hicolor/$s/apps/localsend_app.png" "$HOME/.local/share/icons/hicolor/$s/apps/"
done
sed -e "s|^Exec=.*|Exec=$HOME/.local/opt/localsend_app/localsend_app %U|" \
    -e "/^Exec=/a TryExec=$HOME/.local/opt/localsend_app/localsend_app" \
    "$STAGE/usr/share/applications/org.localsend.localsend_app.desktop" > "$HOME/.local/share/applications/org.localsend.localsend_app.desktop"
ln -sf "$HOME/.local/opt/localsend_app/localsend_app" "$HOME/.local/bin/localsend_app"
rm -rf "$STAGE"
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true
echo "LocalSend installed: $(du -sh "$HOME/.local/opt/localsend_app" | cut -f1)"

echo; echo "== 3. opencode =="
cp -a "$HOME/.opencode/bin/opencode" "$BK/opencode-1.18.4"
tar -czf "$BK/opencode-config-data.tgz" -C "$HOME" .config/opencode .local/share/opencode .local/state/opencode 2>/dev/null || true
cp -a "$HOME/.bashrc" "$BK/bashrc"
echo "old: $("$HOME/.opencode/bin/opencode" --version)"
( cd "$P/downloads/opencode" && sha256sum install-v2.sh | grep -q b60226508704fc97d7b9d12ae6d4a6f819dfe02b22c190a0425c14ef632b056b ) || { echo "ABORT: installer changed since review"; exit 1; }
bash "$P/downloads/opencode/install-v2.sh" --no-modify-path 2>&1 | grep -v "^$" | tail -6
echo "new: $("$HOME/.opencode/bin/opencode" --version)"
cmp -s "$BK/bashrc" "$HOME/.bashrc" && echo ".bashrc unchanged" || echo ".bashrc CHANGED"

echo; echo "== LocalSend test launch =="
nohup "$HOME/.local/opt/localsend_app/localsend_app" >"$P/reports/localsend-first-run.log" 2>&1 &
sleep 12
xwininfo -root -tree 2>/dev/null | grep -i 'localsend' | head -2 || echo "no LocalSend window yet"
ss -lntu 2>/dev/null | grep 53317 || echo "port 53317 not listening yet"
echo "Backup: $BK"
echo "APPS2 DONE"
