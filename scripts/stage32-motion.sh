#!/bin/bash
# Stage 32: one motion system for the five window animations.
#   - glass-motion@liquid-glass (new): open, close, maximize, unmaximize, tile
#   - Magic Lamp patch: no jiggle, symmetric easing (restore = minimize reversed), fade at the icon end, 340 ms
#   - dock patch: the rise that receives a minimizing window is 200 ms with no overshoot
# Rollback: bash scripts/stage32-motion.sh --rollback <backup dir>
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"
EXT="$HOME/.local/share/cinnamon/extensions"
ML="$EXT/CinnamonMagicLamp@klangman/5.6/extension.js"
MS="$HOME/.config/cinnamon/spices/CinnamonMagicLamp@klangman/CinnamonMagicLamp@klangman.json"
DK="$EXT/centered-cinnamon-dock@mostlynick3/6.4/extension.js"
UUID="glass-motion@liquid-glass"
reload() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon \
    --method org.Cinnamon.ReloadXlet "$1" EXTENSION >/dev/null; }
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

# Stage 32b: a ReloadXlet followed straight away by an enabled-extensions change loaded the dock extension twice
# (22:27:28.749 and .754); the second enable() ran on top of the first and the top bar and dock fell back to plain
# full-width panels. Extensions are now restarted one at a time with a clean disable -> enable, with pauses.
restart_ext() {
    gsettings set org.cinnamon enabled-extensions "$(edit_list remove "$1")"; sleep 2
    gsettings set org.cinnamon enabled-extensions "$(edit_list add "$1")"; sleep 2
}

if [ "${1:-}" = "--rollback" ]; then
    BK="${2:?give the backup dir}"
    gsettings set org.cinnamon enabled-extensions "$(edit_list remove "$UUID")"; sleep 2   # unblocks Cinnamon's handlers
    cp -p "$BK/magic-lamp-extension.js" "$ML"; cp -p "$BK/magic-lamp-settings.json" "$MS"; cp -p "$BK/dock-extension.js" "$DK"
    restart_ext CinnamonMagicLamp@klangman
    restart_ext centered-cinnamon-dock@mostlynick3
    echo "Stage 32 rolled back"; exit 0
fi

BK="$P/backup/stage32-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK"
cp -p "$ML" "$BK/magic-lamp-extension.js"; cp -p "$MS" "$BK/magic-lamp-settings.json"; cp -p "$DK" "$BK/dock-extension.js"
gsettings get org.cinnamon enabled-extensions > "$BK/enabled-extensions.txt"
echo "backup: $BK"

install -m 644 "$P/extensions/magic-lamp-patched.js" "$ML"
python3 -I - "$MS" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
for k, v in (("duration", 340), ("x-tiles", 8), ("y-tiles", 24)):
    print(f"  magic lamp {k}: {d[k]['value']} -> {v}"); d[k]["value"] = v
json.dump(d, open(p, "w"), indent=4)
EOF
install -m 644 "$P/extensions/centered-cinnamon-dock-patched.js" "$DK"
restart_ext CinnamonMagicLamp@klangman
restart_ext centered-cinnamon-dock@mostlynick3

mkdir -p "$EXT/$UUID"
cp -a "$P/extensions/$UUID/." "$EXT/$UUID/"
gsettings set org.cinnamon enabled-extensions "$(edit_list add "$UUID")"
sleep 2
tail -n 80 ~/.xsession-errors | grep -E "JS ERROR|glass-motion|Loaded extension (glass-motion|CinnamonMagicLamp|centered)" | tail -6
echo STAGE32-OK
