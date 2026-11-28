#!/bin/bash
# Stage 29 check: screenshot of the top bar (read only).
S="$HOME/liquid-glass-project/screenshots"
sleep 1
gnome-screenshot -f "$S/stage29-topbar-full.png" || exit 1
python3 -I - "$S" <<'EOF'
import sys
from PIL import Image
s = sys.argv[1]
im = Image.open(s + "/stage29-topbar-full.png")
im.crop((0, 0, im.width, 56)).resize((im.width * 2, 112)).save(s + "/stage29-topbar.png")
print("SHOT-OK")
EOF
