#!/bin/bash
# Slow-motion capture of the Magic Lamp minimize on a test calculator window (no user windows touched).
# Usage: capture-magic-lamp.sh <tag>   -> screenshots/lamp-<tag>-{1,2,3,4}.png
P="$HOME/liquid-glass-project"; TAG="${1:-x}"
S="$HOME/.config/cinnamon/spices/CinnamonMagicLamp@klangman/CinnamonMagicLamp@klangman.json"
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
setdur() { python3 -I -c "import json,sys; p=sys.argv[1]; d=json.load(open(p)); d['duration']['value']=int(sys.argv[2]); json.dump(d,open(p,'w'),indent=4)" "$S" "$1"
          gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.ReloadXlet CinnamonMagicLamp@klangman EXTENSION >/dev/null; }

OLD=$(python3 -I -c "import json,sys; print(json.load(open(sys.argv[1]))['duration']['value'])" "$S")
setdur 3200; sleep 1
gnome-calculator >/dev/null 2>&1 &
FIND="let w = global.get_window_actors().map(a => a.meta_window).find(x => (x.get_wm_class() || '').toLowerCase().includes('calculator'));"
for i in $(seq 1 40); do r=$(ev "$FIND !!w"); [[ "$r" == *true* ]] && break; sleep 0.25; done
sleep 1.5
# Put the window somewhere typical (upper middle), a bit larger.
ev "$FIND w.move_resize_frame(false, 420, 120, 520, 520); 'placed'" >/dev/null
sleep 1
ev "$FIND w.minimize(); 'go'" >/dev/null
for n in 1 2 3 4; do gnome-screenshot -f "$P/screenshots/lamp-$TAG-$n.png"; sleep 0.25; done
sleep 2.5
setdur "$OLD"
ev "global.get_window_actors().map(a => a.meta_window).filter(x => (x.get_wm_class() || '').toLowerCase().includes('calculator')).forEach(x => x.delete(global.get_current_time())); 'closed'" >/dev/null
echo "CAPTURE-DONE duration restored to $OLD"
