#!/bin/bash
# 1. LocalSend from Flathub (official option on localsend.org), USER installation: no sudo/polkit.
# 2. opencode CLI 1.18.4 -> OpenCode 2 with the reviewed official installer (downloads/opencode/install-v2.sh).
#    PATH line already exists in ~/.bashrc, so --no-modify-path. Old binary + config backed up first.
set -euo pipefail
P="$HOME/liquid-glass-project"
BK="$P/backup/apps-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"

echo "== LocalSend =="
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user -y --noninteractive flathub org.localsend.localsend_app 2>&1 | tail -4
flatpak info --user org.localsend.localsend_app | grep -E "Version|Origin|Installation"

echo; echo "== opencode =="
cp -a "$HOME/.opencode/bin/opencode" "$BK/opencode-1.18.4"
tar -czf "$BK/opencode-config-data.tgz" -C "$HOME" .config/opencode .local/share/opencode .local/state/opencode 2>/dev/null || true
cp -a "$HOME/.bashrc" "$BK/bashrc"
echo "old: $("$HOME/.opencode/bin/opencode" --version)"
( cd "$P/downloads/opencode" && sha256sum install-v2.sh | grep -q b60226508704fc97d7b9d12ae6d4a6f819dfe02b22c190a0425c14ef632b056b ) || { echo "ABORT: installer changed since review"; exit 1; }
bash "$P/downloads/opencode/install-v2.sh" --no-modify-path 2>&1 | grep -v "^$" | tail -8
echo "new: $("$HOME/.opencode/bin/opencode" --version)"
cmp -s "$BK/bashrc" "$HOME/.bashrc" && echo ".bashrc unchanged" || echo ".bashrc CHANGED"
echo "Backup: $BK"
echo "APPS DONE"
