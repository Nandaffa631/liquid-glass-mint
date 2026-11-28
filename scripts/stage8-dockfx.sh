#!/bin/bash
# Stage 8: macOS-style dock effects (magnification that grows upward + neighbours spread, launch bounce).
# User-level only. Rollback: see CHANGELOG "Stage 8".
set -euo pipefail
P="$HOME/liquid-glass-project"
UUID="mac-dock-fx@liquid-glass"
DOCKCFG="$HOME/.config/cinnamon/spices/centered-cinnamon-dock@mostlynick3/centered-cinnamon-dock@mostlynick3.json"
BK="$P/backup/stage8-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
gsettings get org.cinnamon enabled-extensions > "$BK/enabled-extensions.txt"
cp -a "$DOCKCFG" "$BK/"

# 1. turn off the dock's own small centred zoom so the two effects do not fight
python3 -I - "$DOCKCFG" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
d["panel-settings"]["value"]["monitor0_bottom"]["zoomEnabled"] = False
json.dump(d, open(p, "w"), indent=4)
print("dock zoomEnabled ->", d["panel-settings"]["value"]["monitor0_bottom"]["zoomEnabled"])
EOF

# 2. install the extension (user-level)
mkdir -p "$HOME/.local/share/cinnamon/extensions"
rm -rf "$HOME/.local/share/cinnamon/extensions/$UUID"
cp -r "$P/extensions/$UUID" "$HOME/.local/share/cinnamon/extensions/"

# 3. enable it
cur="$(gsettings get org.cinnamon enabled-extensions)"
new="$(python3 -I -c 'import ast,sys; l=ast.literal_eval(sys.argv[1].removeprefix("@as ")); u=sys.argv[2]; l += [] if u in l else [u]; print(str(l))' "$cur" "$UUID")"
gsettings set org.cinnamon enabled-extensions "$new"
echo "extensions: $new"

# 4. restart Cinnamon so the dock re-reads its settings (windows stay open)
MARK=$(wc -l < "$HOME/.xsession-errors" 2>/dev/null || echo 0)
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false || true
sleep 8
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
echo "== new log lines mentioning the extension (empty = no errors) =="
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" 2>/dev/null | grep -iE "mac-dock-fx|JS ERROR" | tail -20 || true

echo
echo ">>> Arahkan mouse ke ikon-ikon di dock sekarang dan gerakkan pelan-pelan. Screenshot dalam 8 detik..."
gnome-screenshot -d 8 -f "$P/screenshots/stage8-dock-hover.png" 2>/dev/null || true
echo "Backup: $BK"
echo "STAGE 8 DONE"
