#!/bin/bash
# Reveal the dock with the pointer at the bottom edge, screenshot the bottom of the screen, put the pointer back.
P="$HOME/liquid-glass-project"; TAG="${1:-final}"
run() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$(sed "s/WHAT/'$1'/" "$P/scripts/js/reveal-dock.js")" >/dev/null; }
run reveal; sleep 1.2
bash "$P/scripts/probe-dock-now.sh"
gnome-screenshot -f "$P/screenshots/dock-revealed-$TAG.png"
run restore
python3 -I -c "
from PIL import Image
im = Image.open('$P/screenshots/dock-revealed-$TAG.png').convert('RGB'); w, h = im.size
c = im.crop((280, h - 110, w - 280, h)); c.resize((c.width * 2, c.height * 2)).save('$P/screenshots/dock-revealed-$TAG-crop.png'); print('saved')"
