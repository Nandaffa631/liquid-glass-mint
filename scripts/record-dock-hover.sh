#!/bin/bash
# Read-only recorder for the dock hover jitter. Arms for up to 10 minutes; when the pointer comes within 60 px of the
# bottom edge it records every 50 ms for 25 s: pointer, dock y / opacity, open window-list preview menus, the first
# icons' magnification. Then prints the samples and a summary to reports/dock-hover.txt.
P="$HOME/liquid-glass-project"
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
ev "const GLib = imports.gi.GLib; const AM = imports.ui.appletManager; global.__lgHov = {armed: true, start: GLib.get_monotonic_time() / 1000, t0: 0, rows: [], done: false}; imports.mainloop.timeout_add(50, () => { let s = global.__lgHov; if (!s) return false; let [x, y] = global.get_pointer(); let now = GLib.get_monotonic_time() / 1000; if (s.armed) { if (y >= global.screen_height - 60) { s.armed = false; s.t0 = now; } else { if (now - s.start > 600000) { s.done = true; return false; } return true; } } let t = now - s.t0; if (t > 25000) { s.done = true; return false; } let p = Main.panelManager.panels.find(q => q && q.panelPosition == 1); let a = (AM.getRunningInstancesForUuid('grouped-window-list@cinnamon.org') || []).find(q => q.panel === p); let menus = 0, sc = []; if (a) { let ws = a.workspaces.find(w => w && w.appGroups && w.appGroups.length); if (ws) ws.appGroups.forEach(g => { if (g.hoverMenu && g.hoverMenu.isOpen) menus++; if (sc.length < 4) sc.push(g.actor.scale_x.toFixed(2)); }); } let f = global.display.get_focus_window(); s.rows.push(Math.round(t) + 'ms ptr=' + x + ',' + y + ' dockY=' + p.actor.y.toFixed(1) + ' op=' + p.actor.opacity + ' w=' + Math.round(p.actor.width) + ' x=' + Math.round(p.actor.x) + ' previews=' + menus + ' menuStack=' + (global.menuStackLength || 0) + ' scale=' + sc.join('/') + ' focusMax=' + (f ? f.get_maximized() : '-')); return true; }); 'armed'"
echo "armed: move the pointer to the dock within 10 minutes"
while true; do
    r=$(ev "global.__lgHov && global.__lgHov.done ? 'done' : (global.__lgHov && !global.__lgHov.armed ? 'recording' : 'armed')")
    [[ "$r" == *done* ]] && break
    sleep 2
done
ev "global.__lgHov.rows.join(' || ')" | sed 's/ || /\n/g' > "$P/reports/dock-hover.txt"
python3 -I - "$P/reports/dock-hover.txt" <<'EOF'
import re, sys
rows = open(sys.argv[1]).read().splitlines()
ys = [float(m.group(1)) for r in rows if (m := re.search(r"dockY=([\d.]+)", r))]
xs = [int(m.group(1)) for r in rows if (m := re.search(r" x=(\d+)", r))]
ws = [int(m.group(1)) for r in rows if (m := re.search(r" w=(\d+)", r))]
flips = sum(1 for a, b, c in zip(ys, ys[1:], ys[2:]) if (b - a) * (c - b) < 0 and abs(b - a) > 0.5)
print(f"samples {len(rows)}, dock y range {min(ys) if ys else '-'}..{max(ys) if ys else '-'}, y direction flips {flips}, "
      f"x range {min(xs) if xs else '-'}..{max(xs) if xs else '-'}, width range {min(ws) if ws else '-'}..{max(ws) if ws else '-'}")
EOF
ev "delete global.__lgHov; 'cleared'" >/dev/null
echo RECORD-DONE
