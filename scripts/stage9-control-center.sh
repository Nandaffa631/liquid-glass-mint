#!/bin/bash
# Stage 9: install the Control Center applet (user-level) on the top bar, just left of the corner bar.
set -euo pipefail
P="$HOME/liquid-glass-project"; UUID="control-center@liquid-glass"
BK="$P/backup/stage9-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
gsettings get org.cinnamon enabled-applets > "$BK/enabled-applets.txt"
mkdir -p "$HOME/.local/share/cinnamon/applets"
rm -rf "$HOME/.local/share/cinnamon/applets/$UUID"
cp -r "$P/applets/$UUID" "$HOME/.local/share/cinnamon/applets/"
cur="$(gsettings get org.cinnamon enabled-applets)"
new="$(python3 -I - "$cur" "$UUID" <<'EOF'
import ast, sys
l = ast.literal_eval(sys.argv[1].removeprefix("@as ")); uuid = sys.argv[2]
if not any(f":{uuid}:" in e for e in l):
    out = []
    for e in l:
        if e.startswith("panel2:right:6:cornerbar@cinnamon.org:"):
            out.append(f"panel2:right:6:{uuid}:20")
            e = e.replace("panel2:right:6:", "panel2:right:7:")
        out.append(e)
    l = out
print(str(l))
EOF
)"
gsettings set org.cinnamon enabled-applets "$new"
echo "applets: $new"
MARK=$(wc -l < "$HOME/.xsession-errors" 2>/dev/null || echo 0)
sleep 6
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" 2>/dev/null | grep -iE "control-center|JS ERROR" | tail -15 || true
gnome-screenshot -f "$P/screenshots/stage9-topbar.png" 2>/dev/null || true
echo "Backup: $BK"
echo "STAGE 9 DONE"
