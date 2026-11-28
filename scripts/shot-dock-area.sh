#!/bin/bash
# Screenshot of the bottom of the screen + the dock actor's geometry (read-only).
P="$HOME/liquid-glass-project"; TAG="${1:-now}"
bash "$P/scripts/probe-dock-now.sh"
gnome-screenshot -f "$P/screenshots/dockarea-$TAG.png"
python3 -I -c "
from PIL import Image
im = Image.open('$P/screenshots/dockarea-$TAG.png').convert('RGB')
w, h = im.size
im.crop((0, h - 160, w, h)).save('$P/screenshots/dockarea-$TAG-bottom.png'); print('saved')"
