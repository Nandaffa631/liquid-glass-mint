#!/bin/bash
# Reinstall Mac Dock FX and reload only that extension (off -> on). Safe: it holds no GObject clients.
set -euo pipefail
P="$HOME/liquid-glass-project"; UUID="mac-dock-fx@liquid-glass"
rm -rf "$HOME/.local/share/cinnamon/extensions/$UUID"
cp -r "$P/extensions/$UUID" "$HOME/.local/share/cinnamon/extensions/"
cur="$(gsettings get org.cinnamon enabled-extensions)"
without="$(python3 -I -c 'import ast,sys; l=ast.literal_eval(sys.argv[1].removeprefix("@as ")); print(str([e for e in l if e!=sys.argv[2]]))' "$cur" "$UUID")"
MARK=$(wc -l < "$HOME/.xsession-errors" 2>/dev/null || echo 0)
gsettings set org.cinnamon enabled-extensions "$without"; sleep 2
gsettings set org.cinnamon enabled-extensions "$cur"; sleep 10
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" 2>/dev/null | grep -iE "mac-dock-fx|JS ERROR" | tail -15 || true
echo "RELOAD DONE"
