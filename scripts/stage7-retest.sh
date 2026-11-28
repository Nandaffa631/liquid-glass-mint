#!/bin/bash
# Stage 7 retest after the crash fix. Waits 30 s after each switch so garbage collection has time to run,
# and checks Cinnamon's PID never changes (a crash + restart would give a new PID).
set -u
GP="$HOME/.local/bin/glass-profile"
PID0=$(pgrep -x cinnamon)
echo "cinnamon PID at start: $PID0"
check() {
  local p; p=$(pgrep -x cinnamon)
  if [ "$p" = "$PID0" ]; then echo "  [$1] cinnamon OK (same PID $p)"; else echo "  [$1] !!! cinnamon PID changed: '$p' (crash?)"; fi
}
wait30() { for i in 1 2 3; do sleep 10; check "$1 +$((i*10))s"; done; }

echo; echo "== 1. Manual gaming ==";  "$GP" gaming;  wait30 gaming
echo; echo "== 2. Manual daily ==";   "$GP" daily;   wait30 daily
echo; echo "== 3. GameMode: fake game runs 35 s =="
gamemoderun sleep 35 &
sleep 5; "$GP" status | head -2
for i in 1 2 3; do sleep 10; check "game +$((i*10+5))s"; done
wait
echo "-- game exited"; sleep 3; "$GP" status | head -2
wait30 "after game"

echo; echo "== Result =="
"$GP" status
echo "new crash reports since start:"; coredumpctl list --since "-5min" --no-pager 2>/dev/null | grep cinnamon || echo "  none"
tail -6 "$HOME/.local/state/glass-profile/log"
echo "RETEST DONE"
