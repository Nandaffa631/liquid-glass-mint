#!/bin/bash
# Stage 38: animated Big Brother eye on the menu button (new extension big-brother-eye@liquid-glass).
# Only adds the new extension to enabled-extensions; nothing else is reloaded.
# Rollback: bash scripts/stage38-eye.sh --rollback
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"; UUID="big-brother-eye@liquid-glass"
DST="$HOME/.local/share/cinnamon/extensions/$UUID"
edit_list() {
python3 -I - "$1" "$2" "$(gsettings get org.cinnamon enabled-extensions)" <<'EOF'
import ast, sys
op, uuid, cur = sys.argv[1], sys.argv[2], sys.argv[3]
lst = [] if cur.strip() in ("@as []", "[]") else ast.literal_eval(cur)
if op == "add" and uuid not in lst: lst.append(uuid)
if op == "remove": lst = [x for x in lst if x != uuid]
print(str(lst))
EOF
}
if [ "${1:-}" = "--rollback" ]; then
    gsettings set org.cinnamon enabled-extensions "$(edit_list remove "$UUID")"
    echo "eye extension disabled (the menu's static eye icon comes back)"; exit 0
fi
mkdir -p "$DST"; cp -a "$P/extensions/$UUID/." "$DST/"
gsettings set org.cinnamon enabled-extensions "$(edit_list add "$UUID")"
sleep 2
grep -n -E "big-brother-eye|JS ERROR" ~/.xsession-errors | tail -3
echo STAGE38-OK
