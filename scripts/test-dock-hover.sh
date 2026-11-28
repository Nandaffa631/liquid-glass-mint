#!/bin/bash
# Automated dock hover test + freeze detector. Usage: test-dock-hover.sh <tag>
# Moves the pointer for ~7 s (then puts it back). Writes reports/dock-hover-<tag>.txt.
P="$HOME/liquid-glass-project"; TAG="${1:-x}"
OUT="$P/reports/dock-hover-$TAG.txt"
exec > >(tee "$OUT") 2>&1
ev() { gdbus call --session --timeout "${2:-25}" --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
ev "eval(imports.byteArray.toString(imports.gi.GLib.file_get_contents('$P/scripts/js/dock-hover-test.js')[1]))"
# freeze detector: reply time of a trivial call every 0.3 s while the test runs
worst=0; fails=0
for i in $(seq 1 30); do
    t0=$(date +%s%N); ev "1" 2 >/dev/null 2>&1 || fails=$((fails + 1)); t1=$(date +%s%N)
    ms=$(( (t1 - t0) / 1000000 )); [ $ms -gt $worst ] && worst=$ms
    sleep 0.3
done
echo "freeze detector: worst reply ${worst} ms, timeouts ${fails}"
for i in $(seq 1 10); do r=$(ev "global.__lgHT && global.__lgHT.done ? 'done' : 'wait'"); [[ "$r" == *done* ]] && break; sleep 0.5; done
ev "global.__lgHT.result" | sed 's/},/},\n/g'
echo DONE
