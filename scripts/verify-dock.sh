#!/bin/bash
# Full dock check after a change: freeze watch while idle, automated hover test, hides after the delay.
# Usage: verify-dock.sh <tag>. Exit 3 if Cinnamon froze (timeouts or a reply over 1 s).
P="$HOME/liquid-glass-project"; TAG="${1:-x}"
ev() { gdbus call --session --timeout "${2:-25}" --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
echo "== idle freeze watch (15 s)"
worst=0; fails=0
for i in $(seq 1 30); do
    t0=$(date +%s%N); ev "1" 2 >/dev/null 2>&1 || fails=$((fails + 1)); t1=$(date +%s%N)
    ms=$(( (t1 - t0) / 1000000 )); [ $ms -gt $worst ] && worst=$ms; sleep 0.5
done
echo "idle: worst reply ${worst} ms, timeouts ${fails}"
if [ $fails -gt 0 ] || [ $worst -gt 1000 ]; then echo "FROZE"; exit 3; fi
echo "== hover test"
bash "$P/scripts/test-dock-hover.sh" "$TAG" | grep -E "freeze detector|hold|sweep|edge|enter" | cut -c1-260
echo "== hidden after the delay? (state every second for 8 s after the test)"
for i in $(seq 1 8); do echo "t+${i}s $(bash "$P/scripts/probe-dock-now.sh")"; sleep 1; done
echo VERIFY-DONE
