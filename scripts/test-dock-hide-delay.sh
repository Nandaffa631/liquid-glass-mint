#!/bin/bash
# Opens a maximized test calculator, reveals the dock, moves the pointer away and reports how long the dock stays.
P="$HOME/liquid-glass-project"
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
FIND="let w = global.get_window_actors().map(a => a.meta_window).find(x => (x.get_wm_class() || '').toLowerCase().includes('calculator'));"
gnome-calculator >/dev/null 2>&1 &
for i in $(seq 1 40); do r=$(ev "$FIND !!w"); [[ "$r" == *true* ]] && break; sleep 0.1; done
sleep 1
ev "$FIND w.maximize(imports.gi.Meta.MaximizeFlags.BOTH); w.activate(global.get_current_time()); 0" >/dev/null
sleep 1.5
ev "eval(imports.byteArray.toString(imports.gi.GLib.file_get_contents('$P/scripts/js/dock-hide-timer.js')[1]))"
for i in $(seq 1 30); do r=$(ev "global.__lgHideMs"); [[ "$r" == *ms* ]] && break; sleep 0.5; done
echo "dock stayed up after the pointer left: $r"
ev "global.get_window_actors().map(a => a.meta_window).filter(x => (x.get_wm_class() || '').toLowerCase().includes('calculator')).forEach(x => x.delete(global.get_current_time())); 'closed'" >/dev/null
