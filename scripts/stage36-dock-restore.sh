#!/bin/bash
# Stage 36: put the dock back exactly as it was before today's dock changes (Stage 30c, 32 dock part, 33, 34 dock
# part, 35), then restart Cinnamon once (no hot reload).
#   code     <- backup/stage30c-20261128-215638/dock-extension.js (the Stage 28 dock code)
#   settings <- backup/stage33-20261128-224749/dock-settings.json  (heightOffset -6, hideDelay 800, hide over maximized)
#   theme    <- backup/stage33-20261128-224749/*.css               (dock button margin 4px 1px)
# Rollback: bash scripts/stage36-dock-restore.sh --rollback <backup dir>
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"
DK="$HOME/.local/share/cinnamon/extensions/centered-cinnamon-dock@mostlynick3/6.4/extension.js"
DS="$HOME/.config/cinnamon/spices/centered-cinnamon-dock@mostlynick3/centered-cinnamon-dock@mostlynick3.json"
TD="$HOME/.themes/LiquidGlass-Dark/cinnamon/cinnamon.css"
TL="$HOME/.themes/LiquidGlass-Light/cinnamon/cinnamon.css"
SRC30="$P/backup/stage30c-20261128-215638"
SRC33="$P/backup/stage33-20261128-224749"
restart_cinnamon() {
    gdbus call --session --timeout 3 --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "global.reexec_self(); 0" >/dev/null 2>&1 || true
    for i in $(seq 1 40); do sleep 0.5
        gdbus call --session --timeout 2 --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "1" >/dev/null 2>&1 && { echo "Cinnamon back"; sleep 3; return 0; }
    done
    echo "WARNING: Cinnamon did not answer within 20 s"
}

if [ "${1:-}" = "--rollback" ]; then
    BK="${2:?give the backup dir}"
    cp -p "$BK/dock-extension.js" "$DK"; cp -p "$BK/dock-settings.json" "$DS"
    cp -p "$BK/LiquidGlass-Dark.css" "$TD"; cp -p "$BK/LiquidGlass-Light.css" "$TL"
    cp -p "$BK/liquidglass-overrides.css" "$P/theme/liquidglass-overrides.css"
    cp -p "$BK/centered-cinnamon-dock-patched.js" "$P/extensions/centered-cinnamon-dock-patched.js"
    restart_cinnamon; echo "Stage 36 rolled back"; exit 0
fi

BK="$P/backup/stage36-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK"
cp -p "$DK" "$BK/dock-extension.js"; cp -p "$DS" "$BK/dock-settings.json"
cp -p "$TD" "$BK/LiquidGlass-Dark.css"; cp -p "$TL" "$BK/LiquidGlass-Light.css"
cp -p "$P/theme/liquidglass-overrides.css" "$BK/liquidglass-overrides.css"
cp -p "$P/extensions/centered-cinnamon-dock-patched.js" "$BK/centered-cinnamon-dock-patched.js"
echo "backup: $BK"

install -m 644 "$SRC30/dock-extension.js" "$DK"
cp -p "$SRC30/dock-extension.js" "$P/extensions/centered-cinnamon-dock-patched.js"
cp -p "$SRC33/dock-settings.json" "$DS"
cp -p "$SRC33/LiquidGlass-Dark.css" "$TD"; cp -p "$SRC33/LiquidGlass-Light.css" "$TL"
cp -p "$SRC33/liquidglass-overrides.css" "$P/theme/liquidglass-overrides.css"
python3 -I -c "import json; b = json.load(open('$DS'))['panel-settings']['value']['monitor0_bottom']; print('dock settings now:', {k: b[k] for k in ('heightOffset', 'hideDelay', 'autoHide', 'hideOnFullscreen')})"
restart_cinnamon
grep -n -E "Loaded extension centered|JS ERROR|LookingGlass/error" ~/.xsession-errors | tail -3
echo STAGE36-OK
