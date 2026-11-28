#!/bin/bash
# Slow-motion capture (Stage 30c): a maximized test calculator minimizes (dock should peek up), then restores
# (jelly settle). Frames: screenshots/lamp2-<tag>-min-N.png and lamp2-<tag>-res-N.png. No user windows touched.
P="$HOME/liquid-glass-project"; TAG="${1:-x}"; SH="$P/screenshots"
S="$HOME/.config/cinnamon/spices/CinnamonMagicLamp@klangman/CinnamonMagicLamp@klangman.json"
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
setdur() { python3 -I -c "import json,sys; p=sys.argv[1]; d=json.load(open(p)); d['duration']['value']=int(sys.argv[2]); json.dump(d,open(p,'w'),indent=4)" "$S" "$1"
           gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.ReloadXlet CinnamonMagicLamp@klangman EXTENSION >/dev/null; }
FIND="let w = global.get_window_actors().map(a => a.meta_window).find(x => (x.get_wm_class() || '').toLowerCase().includes('calculator'));"

OLD=$(python3 -I -c "import json,sys; print(json.load(open(sys.argv[1]))['duration']['value'])" "$S")
setdur 2600; sleep 1
gnome-calculator >/dev/null 2>&1 &
for i in $(seq 1 40); do r=$(ev "$FIND !!w"); [[ "$r" == *true* ]] && break; sleep 0.25; done
sleep 1.2
ev "$FIND w.maximize(imports.gi.Meta.MaximizeFlags.BOTH); w.activate(global.get_current_time()); 'max'" >/dev/null
sleep 1.8   # let the dock hide over the maximized window
gnome-screenshot -f "$SH/lamp2-$TAG-min-0.png"
ev "$FIND w.minimize(); 'go'" >/dev/null
for n in 1 2 3 4; do gnome-screenshot -f "$SH/lamp2-$TAG-min-$n.png"; sleep 0.15; done
sleep 2.5
ev "$FIND w.unminimize(); w.activate(global.get_current_time()); 'back'" >/dev/null
for n in 1 2 3 4 5; do gnome-screenshot -f "$SH/lamp2-$TAG-res-$n.png"; sleep 0.15; done
sleep 2
setdur "$OLD"
ev "global.get_window_actors().map(a => a.meta_window).filter(x => (x.get_wm_class() || '').toLowerCase().includes('calculator')).forEach(x => x.delete(global.get_current_time())); 'closed'" >/dev/null
python3 -I - "$SH" "$TAG" <<'EOF'
import sys
from PIL import Image
sh, tag = sys.argv[1], sys.argv[2]
for kind, ns in (("min", range(0, 5)), ("res", range(1, 6))):
    ims = [Image.open(f"{sh}/lamp2-{tag}-{kind}-{n}.png").convert("RGB") for n in ns]
    w, h = ims[0].size; s = 0.4; tw, th = int(w * s), int(h * s)
    out = Image.new("RGB", (tw * 3, th * 2), (40, 40, 40))
    for i, im in enumerate(ims): out.paste(im.resize((tw, th)), ((i % 3) * tw, (i // 3) * th))
    out.save(f"{sh}/lamp2-{tag}-{kind}-grid.png")
print("grids saved")
EOF
echo "CAPTURE2-DONE duration restored to $OLD"
