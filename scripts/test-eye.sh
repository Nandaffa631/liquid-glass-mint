#!/bin/bash
# Eye test: pointer to five spots, sample the eye; count stage repaints while idle; screenshot the top bar.
P="$HOME/liquid-glass-project"
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
ev "eval(imports.byteArray.toString(imports.gi.GLib.file_get_contents('$P/scripts/js/eye-test.js')[1]))"
sleep 6
ev "global.__lgEye" | sed 's/ || /\n/g'
gnome-screenshot -f "$P/screenshots/eye-now.png"
python3 -I -c "
from PIL import Image
im = Image.open('$P/screenshots/eye-now.png').convert('RGB')
im.crop((470, 0, 900, 40)).resize((1290, 120)).save('$P/screenshots/eye-now-crop.png'); print('saved')"
