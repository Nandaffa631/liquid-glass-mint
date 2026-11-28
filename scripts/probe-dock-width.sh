#!/bin/bash
# Who sets the dock to full width? Logs every width/x/y change of the dock panel actor with the JS call stack,
# while a test calculator is maximized (dock hides) and unmaximized (dock shows). No user windows touched.
P="$HOME/liquid-glass-project"
exec > >(tee "$P/reports/probe-dock-width.txt") 2>&1
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
FIND="let w = global.get_window_actors().map(a => a.meta_window).find(x => (x.get_wm_class() || '').toLowerCase().includes('calculator'));"
ev "try { imports.misc.fileUtils; eval(imports.byteArray.toString(imports.gi.GLib.file_get_contents('$P/scripts/js/dock-width-log.js')[1])); } catch (e) { 'ERR ' + e }"
gnome-calculator >/dev/null 2>&1 &
for i in $(seq 1 40); do r=$(ev "$FIND !!w"); [[ "$r" == *true* ]] && break; sleep 0.1; done
sleep 1.5
ev "$FIND w.activate(global.get_current_time()); w.maximize(imports.gi.Meta.MaximizeFlags.BOTH); 'max'" >/dev/null
sleep 7
ev "$FIND w.unmaximize(imports.gi.Meta.MaximizeFlags.BOTH); 'unmax'" >/dev/null
sleep 7
ev "global.__lgW.ids.forEach(id => global.__lgW.actor.disconnect(id)); global.__lgW.rows.join(' || ')" | sed 's/ || /\n/g'
ev "global.get_window_actors().map(a => a.meta_window).filter(x => (x.get_wm_class() || '').toLowerCase().includes('calculator')).forEach(x => x.delete(global.get_current_time())); delete global.__lgW; 'cleanup'"
echo DONE
