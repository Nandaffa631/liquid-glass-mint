#!/bin/bash
# Where does a frame's time go during minimize / restore / maximize? Records stage before-paint and after-paint:
#   paint = after-paint - before-paint (drawing, incl. effects like blur), gap = from one after-paint to the next
#   before-paint (main-loop work outside painting: JS handlers, layout, allocation). Test calculator only.
P="$HOME/liquid-glass-project"
exec > >(tee "$P/reports/probe-frame-budget.txt") 2>&1
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
FIND="let w = global.get_window_actors().map(a => a.meta_window).find(x => (x.get_wm_class() || '').toLowerCase().includes('calculator'));"
start() { ev "const GLib = imports.gi.GLib; global.__lgB = []; global.__lgA = []; if (global.__lgBP) global.stage.disconnect(global.__lgBP); if (global.__lgAP) global.stage.disconnect(global.__lgAP); global.__lgBP = global.stage.connect('before-paint', () => global.__lgB.push(GLib.get_monotonic_time())); global.__lgAP = global.stage.connect('after-paint', () => global.__lgA.push(GLib.get_monotonic_time())); 0" >/dev/null; }
report() { ev "let B = global.__lgB, A = global.__lgA, paint = [], gap = []; for (let i = 0; i < A.length; i++) { let b = B.filter(x => x <= A[i]).pop(); if (b !== undefined) paint.push((A[i] - b) / 1000); let nb = B.find(x => x > A[i]); if (nb !== undefined) gap.push((nb - A[i]) / 1000); } let s = v => v.sort((p, q) => p - q); s(paint); s(gap); let md = v => v.length ? v[v.length >> 1].toFixed(1) : '-'; let mx = v => v.length ? v[v.length - 1].toFixed(1) : '-'; '$1: frames ' + A.length + ' | paint median ' + md(paint) + ' max ' + mx(paint) + ' | between-frames median ' + md(gap) + ' max ' + mx(gap)"; }
stopr() { ev "global.stage.disconnect(global.__lgBP); global.stage.disconnect(global.__lgAP); global.__lgBP = global.__lgAP = 0; 0" >/dev/null; }

gnome-calculator >/dev/null 2>&1 &
for i in $(seq 1 40); do r=$(ev "$FIND !!w"); [[ "$r" == *true* ]] && break; sleep 0.1; done
sleep 1
ev "$FIND w.move_resize_frame(false, 420, 140, 430, 504); w.activate(global.get_current_time()); 0" >/dev/null
sleep 0.8
for round in 1 2; do
  start; ev "$FIND w.minimize(); 0" >/dev/null; sleep 0.36; report "minimize #$round"; stopr; sleep 0.5
  start; ev "$FIND w.unminimize(); w.activate(global.get_current_time()); 0" >/dev/null; sleep 0.36; report "restore  #$round"; stopr; sleep 0.5
  start; ev "$FIND w.maximize(imports.gi.Meta.MaximizeFlags.BOTH); 0" >/dev/null; sleep 0.28; report "maximize #$round"; stopr; sleep 0.5
  start; ev "$FIND w.unmaximize(imports.gi.Meta.MaximizeFlags.BOTH); 0" >/dev/null; sleep 0.28; report "unmax    #$round"; stopr; sleep 0.5
done
echo "== what reacts to minimize (handlers on the window manager's minimize signal, by id)"
ev "const GObject = imports.gi.GObject; let ids = []; for (let id = 1; id < 40000; id++) { try { if (GObject.signal_handler_is_connected(global.window_manager, id)) ids.push(id); } catch (e) {} } ids.length + ' handlers on window_manager'"
ev "global.get_window_actors().map(a => a.meta_window).filter(x => (x.get_wm_class() || '').toLowerCase().includes('calculator')).forEach(x => x.delete(global.get_current_time())); 0" >/dev/null
echo DONE
