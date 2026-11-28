#!/bin/bash
# Bisect helper: set dock heightOffset and hideDelay (hide over maximized windows mode), restart Cinnamon, verify.
# Usage: try-dock-config.sh <heightOffset> <hideDelay> <tag>
P="$HOME/liquid-glass-project"
DS="$HOME/.config/cinnamon/spices/centered-cinnamon-dock@mostlynick3/centered-cinnamon-dock@mostlynick3.json"
python3 -I - "$DS" "$1" "$2" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p)); b = d["panel-settings"]["value"]["monitor0_bottom"]
b["heightOffset"] = int(sys.argv[2]); b["hideDelay"] = int(sys.argv[3]); b["autoHide"] = False; b["hideOnFullscreen"] = True
json.dump(d, open(p, "w"), indent=4)
print("dock settings:", {k: b[k] for k in ("heightOffset", "hideDelay", "autoHide", "hideOnFullscreen")})
EOF
bash "$P/scripts/restart-cinnamon.sh"
bash "$P/scripts/verify-dock.sh" "$3"
