#!/bin/bash
# Read-only: state of the top bar and dock panels (size, position, style, the dock extension's per-panel state),
# the work area, and a screenshot of the top and bottom edges.
P="$HOME/liquid-glass-project"
exec > >(tee "$P/reports/probe-panels.txt") 2>&1
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
ev "Main.panelManager.panels.filter(p => p).map(p => 'panel' + p.panelId + ' pos=' + p.panelPosition + ' x=' + p.actor.x + ' y=' + p.actor.y + ' w=' + p.actor.width + ' h=' + p.actor.height + ' op=' + p.actor.opacity + ' style=[' + (p.actor.get_style() || '').slice(0, 160) + '] class=' + p.actor.get_style_class_name()).join(' ;; ')" | sed 's/ ;; /\n/g'
ev "let wa = global.display.get_focus_window() ? global.display.get_focus_window().get_work_area_current_monitor() : Main.layoutManager.getWorkAreaForMonitor(0); 'work area ' + [wa.x, wa.y, wa.width, wa.height].join(',')"
ev "let ext = imports.ui.extensionSystem; Object.keys(ext.extensionStateObjs || {}).join(',')" 2>/dev/null
gsettings get org.cinnamon enabled-extensions
grep -n -E "centered-cinnamon-dock|JS ERROR" ~/.xsession-errors | tail -12
gnome-screenshot -f "$P/screenshots/panels-now.png"
python3 -I - "$P/screenshots" <<'EOF'
import sys
from PIL import Image
s = sys.argv[1]
im = Image.open(s + "/panels-now.png").convert("RGB")
w, h = im.size
top = im.crop((0, 0, w, 50)); bot = im.crop((0, h - 70, w, h))
out = Image.new("RGB", (w, 120)); out.paste(top, (0, 0)); out.paste(bot, (0, 50))
out.save(s + "/panels-now-edges.png"); print("edges saved")
EOF
echo DONE
