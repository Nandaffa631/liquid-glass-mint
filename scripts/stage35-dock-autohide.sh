#!/bin/bash
# Stage 35: the dock always hides (macOS-style auto-hide) 5.5 s after the pointer leaves it, with or without a
# maximized window, and never rises over a fullscreen game. Also repairs the dock left inactive by Stage 33/34.
#
# Why the dock stopped hiding: Stage 33/34 restarted it by removing it from enabled-extensions and adding it back.
# Cinnamon caches extension modules by file size (misc/fileUtils.js), so the unchanged file came back as the old
# module whose state disable() had just torn down, and its auto-hide loop never ran again (dock stayed at y 718,
# opacity 255 over a maximized Chrome). ReloadXlet drops that cache. It is used once, alone, with no
# enabled-extensions change around it (both at once loaded the dock twice in Stage 32).
#
# Rollback: bash scripts/stage35-dock-autohide.sh --rollback <backup dir>
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"
DS="$HOME/.config/cinnamon/spices/centered-cinnamon-dock@mostlynick3/centered-cinnamon-dock@mostlynick3.json"
DK="$HOME/.local/share/cinnamon/extensions/centered-cinnamon-dock@mostlynick3/6.4/extension.js"
reload_dock() {
    sleep 1
    gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon \
        --method org.Cinnamon.ReloadXlet centered-cinnamon-dock@mostlynick3 EXTENSION >/dev/null
    sleep 3
}

if [ "${1:-}" = "--rollback" ]; then
    BK="${2:?give the backup dir}"
    cp -p "$BK/dock-settings.json" "$DS"; cp -p "$BK/dock-extension.js" "$DK"; reload_dock
    echo "Stage 35 rolled back"; exit 0
fi

BK="$P/backup/stage35-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK"; cp -p "$DS" "$BK/dock-settings.json"; cp -p "$DK" "$BK/dock-extension.js"
echo "backup: $BK"

install -m 644 "$P/extensions/centered-cinnamon-dock-patched.js" "$DK"
python3 -I - "$DS" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
b = d["panel-settings"]["value"]["monitor0_bottom"]
for k, v in (("autoHide", True), ("hideOnFullscreen", False), ("hideDelay", 5500)):
    print(f"  dock {k}: {b.get(k)} -> {v}"); b[k] = v
json.dump(d, open(p, "w"), indent=4)
EOF
reload_dock
tail -n 40 ~/.xsession-errors | grep -E "JS ERROR|LookingGlass/error|Loaded extension centered" | tail -3
echo STAGE35-OK
