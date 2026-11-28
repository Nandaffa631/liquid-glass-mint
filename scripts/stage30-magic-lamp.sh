#!/bin/bash
# Stage 30: Magic Lamp minimize effect (klangman/CinnamonMagicLamp, GPL-3.0, commit 886a883, reviewed first).
# Rollback: bash scripts/stage30-magic-lamp.sh --rollback
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"
UUID="CinnamonMagicLamp@klangman"
SRC="$P/downloads/magic-lamp/src/$UUID"
DST="$HOME/.local/share/cinnamon/extensions/$UUID"

edit_list() {  # edit_list add|remove UUID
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
    echo "Magic Lamp disabled (files left in $DST). Cinnamon's own minimize effect is back."
    exit 0
fi

BK="$P/backup/stage30-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK"
gsettings get org.cinnamon enabled-extensions > "$BK/enabled-extensions.txt"
echo "backup: $BK"

# Record exactly what was reviewed and installed.
( cd "$SRC/.." && find "$UUID" -type f -print0 | sort -z | xargs -0 sha256sum ) > "$P/downloads/magic-lamp/SHA256SUMS"

mkdir -p "$DST"
cp -a "$SRC/." "$DST/"
gsettings set org.cinnamon enabled-extensions "$(edit_list add "$UUID")"
echo "enabled-extensions: $(gsettings get org.cinnamon enabled-extensions)"
echo STAGE30-OK
