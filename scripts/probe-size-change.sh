#!/bin/bash
# Which size-change signals arrive on maximize/unmaximize, with what arguments, and what _shouldAnimate says.
P="$HOME/liquid-glass-project"
exec > >(tee "$P/reports/probe-size-change.txt") 2>&1
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
FIND="let w = global.get_window_actors().map(a => a.meta_window).find(x => (x.get_wm_class() || '').toLowerCase().includes('calculator'));"
gnome-calculator >/dev/null 2>&1 &
for i in $(seq 1 40); do r=$(ev "$FIND !!w"); [[ "$r" == *true* ]] && break; sleep 0.1; done
sleep 1.2
ev "global.__lgLog = []; global.__lgIds = ['size-change', 'size-changed'].map(s => global.window_manager.connect(s, (wm, a, which, old) => { if (!(a.meta_window.get_wm_class() || '').toLowerCase().includes('calculator')) return; let r = old ? [old.x, old.y, old.width, old.height].join(',') : '-'; global.__lgLog.push(s + ' which=' + which + ' old=' + r + ' info=' + !!a.__animationInfo + ' pending=' + Main.wm._resizePending.has(a)); })); 'listening'"
ev "$FIND let a = w.get_compositor_private(); JSON.stringify({shouldAnimate: Main.wm._shouldAnimate(a, [0]), original: Main.wm._shouldAnimateManager_Original_Function ? Main.wm._shouldAnimateManager_Original_Function.call(Main.wm, a, [0]) : 'n/a', modalCount: Main.modalCount, animations: Main.animations_enabled, windowsFx: Main.wm.desktop_effects_windows, sizeFx: Main.wm.desktop_effects_size_change})"
ev "$FIND w.activate(global.get_current_time()); w.maximize(imports.gi.Meta.MaximizeFlags.BOTH); 'max'" >/dev/null; sleep 1
ev "$FIND w.unmaximize(imports.gi.Meta.MaximizeFlags.BOTH); 'unmax'" >/dev/null; sleep 1
ev "global.__lgLog.join(' | ')" | sed 's/ | /\n/g'
ev "global.__lgIds.forEach(id => global.window_manager.disconnect(id)); global.get_window_actors().map(a => a.meta_window).filter(x => (x.get_wm_class() || '').toLowerCase().includes('calculator')).forEach(x => x.delete(global.get_current_time())); 'cleanup'"
echo DONE
