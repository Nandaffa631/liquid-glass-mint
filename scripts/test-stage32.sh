#!/bin/bash
# Stage 32 tests on a test calculator window only (no user windows are touched).
# For each animation: frame pacing (intervals between painted frames during the animation), the window's state
# afterwards (no clip / translation / scale / opacity left behind, bookkeeping sets empty), and geometry round trip.
# With "slow" as $1 it also takes slow-motion frames of open / maximize / unmaximize / close.
P="$HOME/liquid-glass-project"
OUT="$P/reports/test-stage32.txt"; SH="$P/screenshots"
exec > >(tee "$OUT") 2>&1
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
FIND="let w = global.get_window_actors().map(a => a.meta_window).find(x => (x.get_wm_class() || '').toLowerCase().includes('calculator'));"
STATE="let a = w.get_compositor_private(); let r = w.get_frame_rect(); JSON.stringify({clip: a.has_clip, tx: a.translation_x, ty: a.translation_y, scale: a.scale_x, opacity: a.opacity, running: !!a.__lgMotion, mapping: Main.wm._mapping.size, destroying: Main.wm._destroying.size, resizing: Main.wm._resizing.size, pending: Main.wm._resizePending.size, frame: [r.x, r.y, r.width, r.height].join(',')})"
mark() { ev "global.__lgT0 = imports.gi.GLib.get_monotonic_time(); 'mark'" >/dev/null; }
pace() {  # $1 = label, $2 = animation length in ms
    ev "let t0 = global.__lgT0, t1 = t0 + $2 * 1000; let f = global.__lgF.filter(x => x >= t0 && x <= t1); let d = []; for (let i = 1; i < f.length; i++) d.push((f[i] - f[i - 1]) / 1000); d.sort((p, q) => p - q); JSON.stringify({anim: '$1', ms: $2, frames: f.length, expected: Math.round($2 / 16.7), median_ms: d.length ? +d[d.length >> 1].toFixed(1) : null, p95_ms: d.length ? +d[Math.floor(d.length * 0.95)].toFixed(1) : null, max_ms: d.length ? +d[d.length - 1].toFixed(1) : null})"
}

echo "== handlers: Cinnamon's blocked ids (expected 1963 map, 1964 destroy, 1962 size-changed)"
ev "JSON.stringify(Main.wm.__lgMotionBlocked)"
echo "== magic lamp duration / glass-motion loaded"
ev "JSON.stringify({lampOwner: (Main.wm._shouldAnimateManager || []).map(o => o.owner)})"

# frame recorder
ev "const GLib = imports.gi.GLib; if (global.__lgFR) global.stage.disconnect(global.__lgFR); global.__lgF = []; global.__lgFR = global.stage.connect('after-paint', () => { global.__lgF.push(GLib.get_monotonic_time()); if (global.__lgF.length > 4000) global.__lgF.splice(0, 2000); }); 'recording'" >/dev/null
# one-shot map timestamp
ev "if (global.__lgMapId) global.window_manager.disconnect(global.__lgMapId); global.__lgMapId = global.window_manager.connect('map', (wm, a) => { if ((a.meta_window.get_wm_class() || '').toLowerCase().includes('calculator')) global.__lgT0 = imports.gi.GLib.get_monotonic_time(); }); 'ok'" >/dev/null

echo "== E. open"
gnome-calculator >/dev/null 2>&1 &
for i in $(seq 1 40); do r=$(ev "$FIND !!w"); [[ "$r" == *true* ]] && break; sleep 0.1; done
sleep 0.6
pace open 220
ev "$FIND $STATE"
ev "global.window_manager.disconnect(global.__lgMapId); global.__lgMapId = 0; 'ok'" >/dev/null
ev "$FIND w.move_resize_frame(false, 420, 140, 520, 520); 'placed'" >/dev/null
sleep 0.8
ev "$FIND w.activate(global.get_current_time()); 'focused'" >/dev/null
sleep 0.5
BEFORE=$(ev "$FIND let r = w.get_frame_rect(); [r.x, r.y, r.width, r.height].join(',')")
echo "frame before maximize: $BEFORE"

echo "== C. maximize"
mark; ev "$FIND w.maximize(imports.gi.Meta.MaximizeFlags.BOTH); 'max'" >/dev/null
sleep 0.6; pace maximize 270; ev "$FIND $STATE"
ev "$FIND let wa = w.get_work_area_current_monitor(); 'work area ' + [wa.x, wa.y, wa.width, wa.height].join(',')"

echo "== D. unmaximize"
mark; ev "$FIND w.unmaximize(imports.gi.Meta.MaximizeFlags.BOTH); 'unmax'" >/dev/null
sleep 0.6; pace unmaximize 270; ev "$FIND $STATE"
echo "frame before maximize was: $BEFORE"

echo "== C2. tile left (Super+Left path)"
mark; ev "$FIND w.tile(imports.gi.Meta.TileMode.LEFT); 'tile'" >/dev/null 2>&1 || true
sleep 0.6; pace tile 270; ev "$FIND $STATE"
ev "$FIND w.unmaximize(imports.gi.Meta.MaximizeFlags.BOTH); 'untile'" >/dev/null; sleep 0.6

echo "== A. minimize (Magic Lamp)"
mark; ev "$FIND w.minimize(); 'min'" >/dev/null
sleep 0.7; pace minimize 345; ev "$FIND $STATE"

echo "== B. unminimize (Magic Lamp)"
mark; ev "$FIND w.unminimize(); w.activate(global.get_current_time()); 'unmin'" >/dev/null
sleep 0.7; pace unminimize 345; ev "$FIND $STATE"

if [ "${1:-}" = "slow" ]; then
    echo "== slow-motion frames (x8)"
    ev "Main.wm.__lgMotionSlow = 8; 'slow'" >/dev/null
    ev "$FIND w.maximize(imports.gi.Meta.MaximizeFlags.BOTH); 'max'" >/dev/null
    for n in 1 2 3 4 5; do gnome-screenshot -f "$SH/motion32-max-$n.png"; sleep 0.1; done
    sleep 1.5
    ev "$FIND w.unmaximize(imports.gi.Meta.MaximizeFlags.BOTH); 'unmax'" >/dev/null
    for n in 1 2 3 4 5; do gnome-screenshot -f "$SH/motion32-unmax-$n.png"; sleep 0.1; done
    sleep 1.5
    ev "$FIND w.delete(global.get_current_time()); 'close'" >/dev/null
    for n in 1 2 3; do gnome-screenshot -f "$SH/motion32-close-$n.png"; sleep 0.05; done
    sleep 1.5
    gnome-calculator >/dev/null 2>&1 &
    for n in 1 2 3 4; do gnome-screenshot -f "$SH/motion32-open-$n.png"; sleep 0.05; done
    sleep 2
    ev "Main.wm.__lgMotionSlow = 1; 'normal'" >/dev/null
fi

echo "== E. close"
mark; ev "$FIND w.delete(global.get_current_time()); 'close'" >/dev/null
sleep 0.6; pace close 180
ev "JSON.stringify({destroying: Main.wm._destroying.size, calculators: global.get_window_actors().filter(a => (a.meta_window.get_wm_class() || '').toLowerCase().includes('calculator')).length})"
ev "global.get_window_actors().map(a => a.meta_window).filter(x => (x.get_wm_class() || '').toLowerCase().includes('calculator')).forEach(x => x.delete(global.get_current_time())); 'cleanup'" >/dev/null
ev "if (global.__lgFR) global.stage.disconnect(global.__lgFR); global.__lgFR = 0; global.__lgF = []; Main.wm.__lgMotionSlow = 1; 'recorder off'" >/dev/null

if [ "${1:-}" = "slow" ]; then
python3 -I - "$SH" <<'EOF'
import sys, os
from PIL import Image
sh = sys.argv[1]
for kind, n in (("max", 5), ("unmax", 5), ("close", 3), ("open", 4)):
    files = [f"{sh}/motion32-{kind}-{i}.png" for i in range(1, n + 1) if os.path.exists(f"{sh}/motion32-{kind}-{i}.png")]
    if not files: continue
    ims = [Image.open(f).convert("RGB") for f in files]
    w, h = ims[0].size; s = 0.4; tw, th = int(w * s), int(h * s)
    out = Image.new("RGB", (tw * 3, th * ((len(ims) + 2) // 3)), (40, 40, 40))
    for i, im in enumerate(ims): out.paste(im.resize((tw, th)), ((i % 3) * tw, (i // 3) * th))
    out.save(f"{sh}/motion32-{kind}-grid.png")
print("grids saved")
EOF
fi
echo "== new JS errors"
tail -n 150 ~/.xsession-errors | grep -E "JS ERROR|glass-motion|liquid-glass dock" | tail -5
echo DONE
