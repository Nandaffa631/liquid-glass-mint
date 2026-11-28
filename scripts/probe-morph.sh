#!/bin/bash
# Does the maximize/unmaximize morph run? Samples the test calculator's actor every 40 ms after the call.
P="$HOME/liquid-glass-project"
exec > >(tee "$P/reports/probe-morph.txt") 2>&1
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
FIND="let w = global.get_window_actors().map(a => a.meta_window).find(x => (x.get_wm_class() || '').toLowerCase().includes('calculator'));"
SAMPLE="global.__lgS = []; let a = w.get_compositor_private(); let t0 = imports.gi.GLib.get_monotonic_time(); let n = 0; imports.mainloop.timeout_add(40, () => { let c = a.has_clip ? a.get_clip().map(v => Math.round(v)).join('x') : '-'; global.__lgS.push(Math.round((imports.gi.GLib.get_monotonic_time() - t0) / 1000) + 'ms clip=' + c + ' t=' + Math.round(a.translation_x) + ',' + Math.round(a.translation_y) + ' run=' + !!a.__lgMotion + ' resizing=' + Main.wm._resizing.has(a) + ' info=' + !!a.__animationInfo); return ++n < ${2:-10}; });"
gnome-calculator >/dev/null 2>&1 &
for i in $(seq 1 40); do r=$(ev "$FIND !!w"); [[ "$r" == *true* ]] && break; sleep 0.1; done
sleep 1.2
ev "$FIND w.activate(global.get_current_time()); 0" >/dev/null; sleep 0.5
ev "Main.wm.__lgMotionSlow = ${1:-1}; 'slow ' + Main.wm.__lgMotionSlow + ' grab ' + global.display.get_grab_op() + ' size-effects ' + Main.wm.desktop_effects_size_change"
ev "$FIND $SAMPLE w.maximize(imports.gi.Meta.MaximizeFlags.BOTH); 'maximize sent'"
sleep 1.2; ev "global.__lgS.join(' | ')" | sed 's/ | /\n/g'
ev "$FIND $SAMPLE w.unmaximize(imports.gi.Meta.MaximizeFlags.BOTH); 'unmaximize sent'"
sleep 1.2; ev "global.__lgS.join(' | ')" | sed 's/ | /\n/g'
ev "Main.wm.__lgMotionSlow = 1; global.get_window_actors().map(a => a.meta_window).filter(x => (x.get_wm_class() || '').toLowerCase().includes('calculator')).forEach(x => x.delete(global.get_current_time())); 'cleanup'"
echo DONE
