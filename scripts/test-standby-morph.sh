#!/bin/bash
# Test: StandBy opened as if by the idle timer (but NO real lock), leave it with a key, record the
# transition with ffmpeg, keep the last frame (hold=1) and measure where its clock ends up.
set -u
P="$HOME/liquid-glass-project"; S="$P/screenshots"; T="$(mktemp -d)"
GLASS_STANDBY_NOLOCK=1 GLASS_STANDBY_HOLD=1 "$HOME/.local/bin/glass-standby" --idle >/dev/null 2>&1 &
SB=$!
sleep 4
ffmpeg -loglevel error -y -f x11grab -framerate 30 -video_size 1366x768 -i "$DISPLAY" -t 2.0 "$T/morph.mp4" &
FF=$!
sleep 0.35
python3 -I -c "
from Xlib import display, X, XK
from Xlib.ext import xtest
d=display.Display(); kc=d.keysym_to_keycode(XK.string_to_keysym('space'))
xtest.fake_input(d, X.KeyPress, kc); xtest.fake_input(d, X.KeyRelease, kc); d.sync()"
wait $FF
gnome-screenshot -f "$S/stage22d-morph-final.png" 2>/dev/null
kill $SB 2>/dev/null; pkill -f "bin/glass-standby" 2>/dev/null
ffmpeg -loglevel error -y -i "$T/morph.mp4" -vf "select='not(mod(n\,4))',scale=455:256,tile=4x3" -frames:v 1 "$S/stage22d-morph-strip.png"
python3 -I - "$S/stage22d-morph-final.png" "$S/stage14-lock-awake2.png" <<'EOF'
import sys
from PIL import Image
for path in sys.argv[1:]:
    im = Image.open(path).convert('L'); px = im.load()
    xs, ys = [], []
    for y in range(200, 560):
        for x in range(0, 450):
            if px[x, y] > 200: xs.append(x); ys.append(y)
    print(path.split('/')[-1], 'clock ink bbox:', (min(xs), min(ys), max(xs), max(ys)) if xs else None)
EOF
echo "MORPH TEST DONE"
