#!/bin/bash
# Stage 30c: genie into the dock icon + jelly jiggle (Magic Lamp patch), dock peeks up on minimize (dock patch).
# Rollback: bash scripts/stage30c-genie-jiggle-dock-peek.sh --rollback <backup dir>
set -euo pipefail
P="$HOME/liquid-glass-project"
ML="$HOME/.local/share/cinnamon/extensions/CinnamonMagicLamp@klangman/5.6/extension.js"
DK="$HOME/.local/share/cinnamon/extensions/centered-cinnamon-dock@mostlynick3/6.4/extension.js"
reload() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon \
    --method org.Cinnamon.ReloadXlet "$1" EXTENSION >/dev/null; }

if [ "${1:-}" = "--rollback" ]; then
    BK="${2:?give the backup dir}"
    cp -p "$BK/magic-lamp-extension.js" "$ML"; cp -p "$BK/dock-extension.js" "$DK"
    reload CinnamonMagicLamp@klangman; reload centered-cinnamon-dock@mostlynick3
    echo "Stage 30c rolled back"; exit 0
fi

BK="$P/backup/stage30c-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK"; cp -p "$ML" "$BK/magic-lamp-extension.js"; cp -p "$DK" "$BK/dock-extension.js"
echo "backup: $BK"
install -m 644 "$P/extensions/magic-lamp-patched.js" "$ML"
install -m 644 "$P/extensions/centered-cinnamon-dock-patched.js" "$DK"
reload CinnamonMagicLamp@klangman
reload centered-cinnamon-dock@mostlynick3
sleep 1
tail -n 60 ~/.xsession-errors | grep -E "JS ERROR|Loaded extension (CinnamonMagicLamp|centered)" | tail -4
echo STAGE30C-OK
