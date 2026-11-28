#!/bin/bash
# Stage 14a: fixes found while the user was away.
#  1. glass-profile: clear Rounded Corners' new-install flag before re-enabling it (no welcome popup after games)
#  2. Control Center: icon bubbles fixed at 30x30 (were stretched in the small tiles)
set -euo pipefail
P="$HOME/liquid-glass-project"
BK="$P/backup/stage14a-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
cp -a "$HOME/.local/bin/glass-profile" "$BK/"
cp -a "$HOME/.local/share/cinnamon/applets/control-center@liquid-glass" "$BK/"
install -m 755 "$P/scripts/glass-profile" "$HOME/.local/bin/glass-profile"
rm -rf "$HOME/.local/share/cinnamon/applets/control-center@liquid-glass"
cp -r "$P/applets/control-center@liquid-glass" "$HOME/.local/share/cinnamon/applets/"
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false || true
sleep 12
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
RC="$HOME/.config/cinnamon/spices/RoundedCorners@klangman/RoundedCorners@klangman.json"
nflag() { python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["new-install"]["value"])' "$RC"; }
echo "== gaming -> daily cycle =="
"$HOME/.local/bin/glass-profile" gaming; sleep 5
echo "new-install while gaming: $(nflag)   (Rounded Corners sets 1 when switched off)"
"$HOME/.local/bin/glass-profile" daily; sleep 6
echo "new-install after daily : $(nflag)   (must be 0: no welcome popup)"
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
grep "JS ERROR" "$HOME/.xsession-errors" | tail -3 || true
echo "Backup: $BK"
echo "STAGE 14a DONE"
