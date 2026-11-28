#!/bin/bash
# Stage 30b: tune Magic Lamp toward the macOS genie.
#   Code patch (extensions/magic-lamp-patched.js): eased timeline (EASE_IN_OUT_SINE, was linear), bend phase 0.42 (was 0.3).
#   Settings: duration 350 -> 520 ms, x-tiles 20 -> 12, y-tiles 20 -> 48 (smoother curve toward a bottom dock).
# Rollback: bash scripts/stage30b-magic-lamp-tune.sh --rollback <backup dir>
set -euo pipefail
P="$HOME/liquid-glass-project"
UUID="CinnamonMagicLamp@klangman"
EXT="$HOME/.local/share/cinnamon/extensions/$UUID/5.6/extension.js"
S="$HOME/.config/cinnamon/spices/$UUID/$UUID.json"
reload() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon \
    --method org.Cinnamon.ReloadXlet "$UUID" EXTENSION >/dev/null; }

if [ "${1:-}" = "--rollback" ]; then
    BK="${2:?give the backup dir}"
    cp -p "$BK/extension.js" "$EXT"; cp -p "$BK/settings.json" "$S"; reload
    echo "Stage 30b rolled back"; exit 0
fi

BK="$P/backup/stage30b-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK"; cp -p "$EXT" "$BK/extension.js"; cp -p "$S" "$BK/settings.json"
echo "backup: $BK"
install -m 644 "$P/extensions/magic-lamp-patched.js" "$EXT"
python3 -I - "$S" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
for k, v in (("duration", 520), ("x-tiles", 12), ("y-tiles", 48), ("effect", 0)):
    print(f"  {k}: {d[k]['value']} -> {v}"); d[k]["value"] = v
json.dump(d, open(p, "w"), indent=4)
EOF
reload
echo STAGE30B-OK
