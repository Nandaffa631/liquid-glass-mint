#!/bin/bash
# Read-only: dock state and Cinnamon reply time once a second for N seconds (default 10).
P="$HOME/liquid-glass-project"
for i in $(seq 1 "${1:-10}"); do
    t0=$(date +%s%N)
    out=$(bash "$P/scripts/probe-dock-now.sh" 2>&1)
    t1=$(date +%s%N)
    echo "$(date +%T) reply $(( (t1 - t0) / 1000000 ))ms $out"
    sleep 1
done
