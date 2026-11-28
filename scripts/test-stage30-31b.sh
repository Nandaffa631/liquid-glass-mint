#!/bin/bash
# Follow-up checks for Stage 30/31: hotkey registry and the Magic Lamp effect while it runs.
P="$HOME/liquid-glass-project"
exec > >(tee "$P/reports/test-stage30-31b.txt") 2>&1
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }

echo "== hotkeys registered by Cinnamon (extension + media keys)"
ev "let out = []; for (let [id, b] of Main.keybindingManager.bindings) { try { out.push(b.name + ' = ' + b.bindings); } catch (e) { out.push('ERR ' + e); } } out.filter(s => /windows-keys|screenshot|Print|Super/.test(s)).join(' ; ')" | sed 's/ ; /\n/g'
echo "== gsettings (window manager keys)"
for k in maximize maximize-vertically push-tile-up push-tile-down switch-to-workspace-down switch-to-workspace-left switch-to-workspace-right panel-run-dialog show-desktop; do
    echo "$k $(gsettings get org.cinnamon.desktop.keybindings.wm $k)"; done
for k in area-screenshot-clip screenshot window-screenshot-clip window-screenshot screensaver home; do
    echo "$k $(gsettings get org.cinnamon.desktop.keybindings.media-keys $k)"; done
echo "show-desklets $(gsettings get org.cinnamon.desktop.keybindings show-desklets)"

echo "== magic lamp effect while running"
gnome-calculator >/dev/null 2>&1 &
FIND="let w = global.get_window_actors().map(a => a.meta_window).find(x => (x.get_wm_class() || '').toLowerCase().includes('calculator'));"
for i in $(seq 1 40); do r=$(ev "$FIND !!w"); [[ "$r" == *true* ]] && break; sleep 0.25; done
sleep 1.5
ev "$FIND w.minimize(); 'minimize sent'"
sleep 0.12
ev "JSON.stringify(global.get_window_actors().filter(a => a.get_effect('minimize-magic-lamp-effect')).map(a => a.meta_window.get_wm_class()))"
sleep 1.5
ev "$FIND w.unminimize(); 'unminimize sent'"
sleep 0.12
ev "JSON.stringify(global.get_window_actors().filter(a => a.get_effect('unminimize-magic-lamp-effect')).map(a => a.meta_window.get_wm_class()))"
sleep 1.5
ev "let n = 0; global.get_window_actors().map(a => a.meta_window).filter(x => (x.get_wm_class() || '').toLowerCase().includes('calculator')).forEach(x => { x.delete(global.get_current_time()); n++; }); 'closed ' + n"
echo "== new errors"
tail -n 200 ~/.xsession-errors | grep -i -E "magic|lamp|windows-keys|JS ERROR" | tail -5
echo DONE
