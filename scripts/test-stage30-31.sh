#!/bin/bash
# Tests for Stage 30 (Magic Lamp) and Stage 31 (Windows keys). Uses only a test calculator window.
P="$HOME/liquid-glass-project"
OUT="$P/reports/test-stage30-31.txt"
exec > >(tee "$OUT") 2>&1
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }

# Re-arm the Win+Shift+S grab: the sound applet held the same combo until it was reloaded.
MK=org.cinnamon.desktop.keybindings.media-keys
V=$(gsettings get $MK area-screenshot-clip)
gsettings set $MK area-screenshot-clip "['<Control><Shift>Print']"; sleep 0.5
gsettings set $MK area-screenshot-clip "$V"; sleep 0.5

# Refresh the installed extension metadata (url added) and reload it.
cp -a "$P/extensions/windows-keys@liquid-glass/." "$HOME/.local/share/cinnamon/extensions/windows-keys@liquid-glass/"
gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.ReloadXlet windows-keys@liquid-glass EXTENSION >/dev/null
sleep 1

echo "== registered hotkeys"
ev "[...Main.keybindingManager.bindings.values()].map(b => b.name + ' = ' + String(b.bindings)).filter(s => /windows-keys|Super|Print|Escape/.test(s)).join('\\n')" | sed 's/\\n/\n/g'
echo "== magic lamp hook owner"
ev "(Main.wm._shouldAnimateManager || []).map(o => o.owner + ' events ' + o.event).join(',')"

echo "== magic lamp on a test window"
gnome-calculator >/dev/null 2>&1 &
for i in $(seq 1 40); do
    r=$(ev "global.get_window_actors().map(a => a.meta_window).some(w => (w.get_wm_class() || '').toLowerCase().includes('calculator'))")
    [[ "$r" == *"true"* ]] && break; sleep 0.25
done
sleep 1
FIND="let w = global.get_window_actors().map(a => a.meta_window).find(x => (x.get_wm_class() || '').toLowerCase().includes('calculator'));"
ev "$FIND w.minimize(); let a = w.get_compositor_private(); JSON.stringify({minimized: w.minimized, lampEffect: !!a.get_effect('minimize-magic-lamp-effect')})"
sleep 1.5
ev "$FIND w.unminimize(); let a = w.get_compositor_private(); JSON.stringify({minimized: w.minimized, lampEffect: !!a.get_effect('unminimize-magic-lamp-effect')})"
sleep 1.5
echo "== Win+Down logic on the test window (maximize, then restore, then minimize)"
ev "$FIND w.maximize(imports.gi.Meta.MaximizeFlags.BOTH); JSON.stringify({maximized: w.get_maximized()})"
sleep 0.8
ev "$FIND if (w.get_maximized()) w.unmaximize(imports.gi.Meta.MaximizeFlags.BOTH); else w.minimize(); JSON.stringify({maximized: w.get_maximized(), minimized: w.minimized})"
sleep 0.8
ev "$FIND if (w.get_maximized()) w.unmaximize(imports.gi.Meta.MaximizeFlags.BOTH); else w.minimize(); JSON.stringify({maximized: w.get_maximized(), minimized: w.minimized})"
sleep 1
ev "let n = 0; global.get_window_actors().map(a => a.meta_window).filter(x => (x.get_wm_class() || '').toLowerCase().includes('calculator')).forEach(x => { x.delete(global.get_current_time()); n++; }); 'closed ' + n"
echo "== errors since install"
grep -n -E "windows-keys|MagicLamp|magic-lamp" ~/.xsession-errors | grep -i -E "error|exception|warning" | tail -5
echo DONE
