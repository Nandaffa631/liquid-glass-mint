#!/bin/bash
# Experiment: genie frame pacing vs. deformation grid size, and the open animation's progress over time.
# Test calculator only. Restores the Magic Lamp settings at the end.
P="$HOME/liquid-glass-project"
exec > >(tee "$P/reports/probe-genie-cost.txt") 2>&1
S="$HOME/.config/cinnamon/spices/CinnamonMagicLamp@klangman/CinnamonMagicLamp@klangman.json"
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
FIND="let w = global.get_window_actors().map(a => a.meta_window).find(x => (x.get_wm_class() || '').toLowerCase().includes('calculator'));"
tiles() { python3 -I -c "import json,sys; p=sys.argv[1]; d=json.load(open(p)); d['x-tiles']['value']=int(sys.argv[2]); d['y-tiles']['value']=int(sys.argv[3]); json.dump(d,open(p,'w'),indent=4)" "$S" "$1" "$2"
          gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.ReloadXlet CinnamonMagicLamp@klangman EXTENSION >/dev/null; sleep 0.8; }
pace() { ev "let t0 = global.__lgT0, t1 = t0 + $2 * 1000; let f = global.__lgF.filter(x => x >= t0 && x <= t1); let d = []; for (let i = 1; i < f.length; i++) d.push((f[i] - f[i - 1]) / 1000); d.sort((p, q) => p - q); '$1: frames ' + f.length + ' median ' + (d.length ? d[d.length >> 1].toFixed(1) : '-') + ' max ' + (d.length ? d[d.length - 1].toFixed(1) : '-')"; }
mark() { ev "global.__lgT0 = imports.gi.GLib.get_monotonic_time(); 0" >/dev/null; }

cp -p "$S" "$P/reports/.magic-lamp-settings.saved"
ev "const GLib = imports.gi.GLib; if (global.__lgFR) global.stage.disconnect(global.__lgFR); global.__lgF = []; global.__lgFR = global.stage.connect('after-paint', () => { global.__lgF.push(GLib.get_monotonic_time()); if (global.__lgF.length > 4000) global.__lgF.splice(0, 2000); }); 0" >/dev/null

echo "== open: actor state every 50 ms after map"
ev "global.__lgOpen = []; if (global.__lgMapId) global.window_manager.disconnect(global.__lgMapId); global.__lgMapId = global.window_manager.connect('map', (wm, a) => { if (!(a.meta_window.get_wm_class() || '').toLowerCase().includes('calculator')) return; let t0 = imports.gi.GLib.get_monotonic_time(); let n = 0; imports.mainloop.timeout_add(50, () => { global.__lgOpen.push(Math.round((imports.gi.GLib.get_monotonic_time() - t0) / 1000) + 'ms s=' + a.scale_x.toFixed(3) + ' o=' + a.opacity + ' mapped=' + a.mapped + ' frames=' + global.__lgF.filter(x => x >= t0).length); return ++n < 12; }); }); 0" >/dev/null
gnome-calculator >/dev/null 2>&1 &
sleep 1.6
ev "global.__lgOpen.join(' | ')" | sed 's/ | /\n/g'
ev "global.window_manager.disconnect(global.__lgMapId); global.__lgMapId = 0; 0" >/dev/null
ev "$FIND w.move_resize_frame(false, 420, 140, 430, 504); w.activate(global.get_current_time()); 0" >/dev/null
sleep 0.8

echo "== genie frame pacing by grid (x-tiles x y-tiles)"
for g in "12 48" "12 24" "8 16" "4 8"; do
    tiles $g
    mark; ev "$FIND w.minimize(); 0" >/dev/null; sleep 0.7; pace "minimize ${g/ /x}" 345
    mark; ev "$FIND w.unminimize(); w.activate(global.get_current_time()); 0" >/dev/null; sleep 0.7; pace "restore  ${g/ /x}" 345
done

echo "== baseline: Cinnamon's own minimize (Magic Lamp unhooked for one run)"
ev "global.__lgSaved = Main.wm._shouldAnimate; Main.wm._shouldAnimate = Main.wm._shouldAnimateManager_Original_Function; 0" >/dev/null
mark; ev "$FIND w.minimize(); 0" >/dev/null; sleep 0.5; pace "cinnamon minimize (120 ms)" 120
mark; ev "$FIND w.unminimize(); w.activate(global.get_current_time()); 0" >/dev/null; sleep 0.5; pace "cinnamon restore (120 ms)" 120
ev "Main.wm._shouldAnimate = global.__lgSaved; delete global.__lgSaved; 0" >/dev/null

cp -p "$P/reports/.magic-lamp-settings.saved" "$S"; rm -f "$P/reports/.magic-lamp-settings.saved"
gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.ReloadXlet CinnamonMagicLamp@klangman EXTENSION >/dev/null
ev "global.get_window_actors().map(a => a.meta_window).filter(x => (x.get_wm_class() || '').toLowerCase().includes('calculator')).forEach(x => x.delete(global.get_current_time())); if (global.__lgFR) global.stage.disconnect(global.__lgFR); global.__lgFR = 0; global.__lgF = []; 0" >/dev/null
echo DONE
