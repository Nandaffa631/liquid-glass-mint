#!/bin/bash
# Read-only: first handler id per window-manager signal (expected: Cinnamon's own, connected at startup),
# whether Clutter timelines accept an actor (frame-clock sync), and the grab-op API.
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
ev "const GObject = imports.gi.GObject; ['map','destroy','size-change','size-changed','minimize','unminimize','kill-window-effects'].map(s => s + '=' + GObject.signal_handler_find(global.window_manager, {signalId: s})).join(' ')"
ev "const Clutter = imports.gi.Clutter; let t = new Clutter.Timeline({actor: global.stage, duration: 10}); 'timeline actor ok: ' + (t.actor === global.stage) + ', cubic bezier: ' + (typeof t.set_cubic_bezier_progress)"
ev "'get_grab_op: ' + (typeof global.display.get_grab_op) + ' value ' + (global.display.get_grab_op ? global.display.get_grab_op() : 'n/a')"
ev "'desktop effects: map=' + Main.wm.desktop_effects_map_type + ' close=' + Main.wm.desktop_effects_close_type + ' size=' + Main.wm.desktop_effects_size_change + ' mult=' + Main.wm.window_effect_multiplier"
