#!/bin/bash
# Stage 37b: Mac Dock FX 1.12 (no magnification while the dock moves) + dock always auto-hides, then one restart.
# Rollback: copy backup/stage37b-*/ files back and run scripts/restart-cinnamon.sh
set -euo pipefail
P="$HOME/liquid-glass-project"
MX="$HOME/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass"
DS="$HOME/.config/cinnamon/spices/centered-cinnamon-dock@mostlynick3/centered-cinnamon-dock@mostlynick3.json"
BK="$P/backup/stage37b-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
cp -a "$MX/." "$BK/mac-dock-fx/"; cp -p "$DS" "$BK/dock-settings.json"; echo "backup: $BK"
cp -a "$P/extensions/mac-dock-fx@liquid-glass/." "$MX/"
python3 -I - "$DS" "${1:-autohide}" <<'PY'
import json, sys
p, mode = sys.argv[1], sys.argv[2]; d = json.load(open(p)); b = d["panel-settings"]["value"]["monitor0_bottom"]
always = (mode == "autohide")
b["autoHide"] = always; b["hideOnFullscreen"] = not always
print("dock settings:", {k: b[k] for k in ("heightOffset", "hideDelay", "autoHide", "hideOnFullscreen")})
json.dump(d, open(p, "w"), indent=4)
PY
bash "$P/scripts/restart-cinnamon.sh"
grep -n -E "Loaded extension (centered|mac-dock)|JS ERROR|LookingGlass/error" ~/.xsession-errors | tail -3
echo STAGE37B-OK
