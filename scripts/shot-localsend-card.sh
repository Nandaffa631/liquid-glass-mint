#!/bin/bash
# Screenshot of the LocalSend card: app windows are hidden for about a second (not moved or minimized, just
# not drawn), the screen is captured, then cropped to the card.
P="$HOME/liquid-glass-project"
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1" >/dev/null; }
SHOW="global.window_group.show(); (global.__lgHidden || []).forEach(a => { try { a.show(); } catch (e) {} }); global.__lgHidden = [];"
trap 'ev "$SHOW"' EXIT
ev "$SHOW global.__lgHidden = global.get_window_actors().filter(a => a.visible && a.meta_window.get_window_type() !== imports.gi.Meta.WindowType.DESKTOP); global.__lgHidden.forEach(a => a.hide());"
sleep 0.5
gnome-screenshot -f "$P/screenshots/stage40-card-full.png"
ev "$SHOW"
python3 -I -c "
import json
from PIL import Image
r = json.load(open('$HOME/.cache/glass-widgets/localsend.json'))
im = Image.open('$P/screenshots/stage40-card-full.png').convert('RGB')
for k, v in r.items():
    box = (max(0, v['x'] - 30), max(0, v['y'] - 30), v['x'] + v['w'] + 30, v['y'] + v['h'] + 30)
    im.crop(box).resize(((box[2] - box[0]) * 2, (box[3] - box[1]) * 2)).save('$P/screenshots/stage40-card.png'); print('card', k, box)"
