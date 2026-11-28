#!/bin/bash
# Stage 33: dock floats a little higher, app icons centred vertically in the pill.
#   - dock heightOffset -6 -> -14 (8 px more gap above the screen edge)
#   - dock app buttons: margin 4px 1px -> 0 1px. The buttons are as tall as the pill (50 px), so the 4 px top margin
#     pushed them down: icon gap was 11 px above, 1 px below (reports/probe-dock-layout.txt).
# Rollback: bash scripts/stage33-dock-float.sh --rollback <backup dir>
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"
DS="$HOME/.config/cinnamon/spices/centered-cinnamon-dock@mostlynick3/centered-cinnamon-dock@mostlynick3.json"
TD="$HOME/.themes/LiquidGlass-Dark/cinnamon/cinnamon.css"
TL="$HOME/.themes/LiquidGlass-Light/cinnamon/cinnamon.css"
UUID="centered-cinnamon-dock@mostlynick3"
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1" >/dev/null; }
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
# Clean disable -> enable with pauses (a ReloadXlet next to a list change loaded it twice, Stage 32b).
restart_dock() {   # Stage 35b: no hot restart of the dock any more (list toggles reused a dead cached module;
                   # reloads stacked leftovers and froze Cinnamon). Settings apply at the next Cinnamon restart.
    echo "  dock settings saved: restart Cinnamon once (Ctrl+Alt+Esc) to apply them"
}

if [ "${1:-}" = "--rollback" ]; then
    BK="${2:?give the backup dir}"
    cp -p "$BK/dock-settings.json" "$DS"; cp -p "$BK/LiquidGlass-Dark.css" "$TD"; cp -p "$BK/LiquidGlass-Light.css" "$TL"
    cp -p "$BK/liquidglass-overrides.css" "$P/theme/liquidglass-overrides.css"
    ev "Main.loadTheme(); 0"; restart_dock
    echo "Stage 33 rolled back"; exit 0
fi

BK="$P/backup/stage33-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK"
cp -p "$DS" "$BK/dock-settings.json"; cp -p "$TD" "$BK/LiquidGlass-Dark.css"; cp -p "$TL" "$BK/LiquidGlass-Light.css"
cp -p "$P/theme/liquidglass-overrides.css" "$BK/liquidglass-overrides.css"
echo "backup: $BK"

# theme: only the dock-button margin line (source + both installed themes)
for f in "$P/theme/liquidglass-overrides.css" "$TD" "$TL"; do
    n=$(grep -c "^  margin: 4px 1px;$" "$f" || true)
    [ "$n" = "1" ] || { echo "ABORT: expected exactly one 'margin: 4px 1px;' in $f, found $n"; exit 1; }
    sed -i 's/^  margin: 4px 1px;$/  margin: 0 1px;  \/* stage 33: was 4px 1px, pushed the icons below the pill centre *\//' "$f"
done

python3 -I - "$DS" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
b = d["panel-settings"]["value"]["monitor0_bottom"]
print(f"  dock heightOffset: {b['heightOffset']} -> -14"); b["heightOffset"] = -14
json.dump(d, open(p, "w"), indent=4)
EOF

ev "Main.loadTheme(); 0"
sleep 1
restart_dock
echo STAGE33-OK
