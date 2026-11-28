#!/bin/bash
# Show the dock (a focused, non-maximized test calculator makes it rise), measure the icon gaps, screenshot the
# bottom of the screen, then close the calculator.
P="$HOME/liquid-glass-project"; TAG="${1:-now}"
exec > >(tee "$P/reports/check-dock-$TAG.txt") 2>&1
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
FIND="let w = global.get_window_actors().map(a => a.meta_window).find(x => (x.get_wm_class() || '').toLowerCase().includes('calculator'));"
gnome-calculator >/dev/null 2>&1 &
for i in $(seq 1 40); do r=$(ev "$FIND !!w"); [[ "$r" == *true* ]] && break; sleep 0.1; done
sleep 1
ev "$FIND w.move_frame(true, 460, 120); w.activate(global.get_current_time()); 0" >/dev/null
sleep 2.5
ev "let p = Main.panelManager.panels.find(p => p && p.panelPosition == 1); let AM = imports.ui.appletManager; let a = (AM.getRunningInstancesForUuid('grouped-window-list@cinnamon.org') || []).find(a => a.panel === p); let g = a.workspaces.find(w => w && w.appGroups && w.appGroups.length).appGroups[0]; let icon = g.iconBox; let y = 0; for (let q = icon; q && q !== p.actor; q = q.get_parent()) y += q.y; 'dock y=' + Math.round(p.actor.y) + ' h=' + p.actor.height + ' gap to screen edge=' + Math.round(global.screen_height - p.actor.y - p.actor.height) + ' | icon top gap=' + Math.round(y) + ' bottom gap=' + Math.round(p.actor.height - y - icon.height)"
gnome-screenshot -f "$P/screenshots/dock-$TAG.png"
python3 -I - "$P/screenshots" "$TAG" <<'EOF'
import sys
from PIL import Image
s, tag = sys.argv[1], sys.argv[2]
im = Image.open(f"{s}/dock-{tag}.png").convert("RGB")
w, h = im.size
c = im.crop((300, h - 90, w - 300, h)); c = c.resize((c.width * 2, c.height * 2))
c.save(f"{s}/dock-{tag}-crop.png"); print("crop saved")
EOF
ev "global.get_window_actors().map(a => a.meta_window).filter(x => (x.get_wm_class() || '').toLowerCase().includes('calculator')).forEach(x => x.delete(global.get_current_time())); 0" >/dev/null
echo DONE
