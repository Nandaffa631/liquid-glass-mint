#!/bin/bash
# Stage 7: install glass-profile, test it by hand, then hook it into GameMode and test that.
set -euo pipefail
P="$HOME/liquid-glass-project"
BK="$P/backup/stage7-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK" "$HOME/.local/bin"
gsettings get org.cinnamon enabled-extensions > "$BK/enabled-extensions.txt"
[ -f "$HOME/.config/gamemode.ini" ] && cp -a "$HOME/.config/gamemode.ini" "$BK/"
install -m 755 "$P/scripts/glass-profile" "$HOME/.local/bin/glass-profile"
GP="$HOME/.local/bin/glass-profile"
gpu() { local s=0; for i in $(seq 1 8); do s=$((s+$(cat /sys/class/drm/card1/device/gpu_busy_percent))); sleep 1; done; echo "$((s/8))%"; }

echo "== Before ==";            "$GP" status; echo "GPU avg: $(gpu)"
echo; echo "== Manual: gaming =="; "$GP" gaming; sleep 3; "$GP" status; echo "GPU avg: $(gpu)"
gnome-screenshot -f "$P/screenshots/stage7-gaming.png" 2>/dev/null || true
echo; echo "== Manual: daily ==";  "$GP" daily; sleep 4; "$GP" status

echo; echo "== Hook into GameMode =="
cat > "$HOME/.config/gamemode.ini" <<EOF
; Added by liquid-glass-project (Stage 7). Other GameMode defaults still come from /usr/share/gamemode/gamemode.ini
[custom]
start=$GP gaming
end=$GP daily
script_timeout=10
EOF
cat "$HOME/.config/gamemode.ini"
systemctl --user restart gamemoded.service 2>/dev/null || true

echo; echo "== GameMode test: 'gamemoderun sleep 10' simulates a game =="
gamemoderun sleep 10 &
sleep 5; echo "-- while the 'game' runs:"; "$GP" status
wait
sleep 4; echo "-- after the 'game' exits:"; "$GP" status

echo; echo "== Log =="; tail -6 "$HOME/.local/state/glass-profile/log"
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
grep -cE 'JS ERROR' "$HOME/.xsession-errors" | sed 's/^/JS errors in session log: /'
echo "Backup: $BK"
echo "STAGE 7 DONE"
