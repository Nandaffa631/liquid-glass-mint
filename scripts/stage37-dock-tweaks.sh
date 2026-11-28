#!/bin/bash
# Stage 37: re-apply the user's dock requests on top of the restored Stage 28 dock code, as settings/theme only:
#   float 14 px (heightOffset -6 -> -14), icons centred (button margin 4px 1px -> 0 1px), hide delay 0.8 -> 5.5 s.
# Optional: "autohide" as $1 also sets autoHide on / hideOnFullscreen off (always hide, macOS style).
# No dock reload: the dock reads its settings live and the theme is reloaded with Main.loadTheme().
# Rollback: bash scripts/stage37-dock-tweaks.sh --rollback <backup dir>
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"
DS="$HOME/.config/cinnamon/spices/centered-cinnamon-dock@mostlynick3/centered-cinnamon-dock@mostlynick3.json"
TD="$HOME/.themes/LiquidGlass-Dark/cinnamon/cinnamon.css"
TL="$HOME/.themes/LiquidGlass-Light/cinnamon/cinnamon.css"
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1" >/dev/null; }

if [ "${1:-}" = "--rollback" ]; then
    BK="${2:?give the backup dir}"
    cp -p "$BK/dock-settings.json" "$DS"; cp -p "$BK/LiquidGlass-Dark.css" "$TD"; cp -p "$BK/LiquidGlass-Light.css" "$TL"
    cp -p "$BK/liquidglass-overrides.css" "$P/theme/liquidglass-overrides.css"
    ev "Main.loadTheme(); 0"; echo "Stage 37 rolled back"; exit 0
fi

BK="$P/backup/stage37-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK"
cp -p "$DS" "$BK/dock-settings.json"; cp -p "$TD" "$BK/LiquidGlass-Dark.css"; cp -p "$TL" "$BK/LiquidGlass-Light.css"
cp -p "$P/theme/liquidglass-overrides.css" "$BK/liquidglass-overrides.css"
echo "backup: $BK"

for f in "$P/theme/liquidglass-overrides.css" "$TD" "$TL"; do
    if grep -q "^  margin: 4px 1px;$" "$f"; then
        sed -i 's/^  margin: 4px 1px;$/  margin: 0 1px;  \/* stage 37: was 4px 1px, pushed the icons below the pill centre *\//' "$f"
    fi
done
python3 -I - "$DS" "${1:-}" <<'EOF'
import json, sys
p, mode = sys.argv[1], sys.argv[2]; d = json.load(open(p)); b = d["panel-settings"]["value"]["monitor0_bottom"]
new = {"heightOffset": -14, "hideDelay": 5500}
if mode == "autohide": new.update({"autoHide": True, "hideOnFullscreen": False})
for k, v in new.items():
    print(f"  dock {k}: {b.get(k)} -> {v}"); b[k] = v
json.dump(d, open(p, "w"), indent=4)
EOF
ev "Main.loadTheme(); 0"
echo STAGE37-OK
