#!/bin/bash
# Same resize test with popup blur off (restored afterwards), to split layout cost between Blur and the menu.
set -u
P="$HOME/liquid-glass-project"; LOG="$HOME/.xsession-errors"
BLUR="$HOME/.config/cinnamon/spices/BlurCinnamon@klangman/BlurCinnamon@klangman.json"
MENU="$HOME/.config/cinnamon/spices/menu@cinnamon.org/0.json"
cp -a "$BLUR" "$P/backup/blur-before-resize-noblur.json"
python3 -I -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["enable-popup-effects"]["value"]=False; json.dump(d,open(p,"w"),indent=4)' "$BLUR"
touch "$HOME/.cache/mac-dock-fx-debug"
rm -rf "$HOME/.local/share/cinnamon/extensions/mac-dock-fx@liquid-glass"; cp -r "$P/extensions/mac-dock-fx@liquid-glass" "$HOME/.local/share/cinnamon/extensions/"
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 12
python3 -I - <<'PY'
import time
from Xlib import display, X, XK
from Xlib.ext import xtest
d = display.Display()
def tap(n):
    c = d.keysym_to_keycode(XK.string_to_keysym(n)); xtest.fake_input(d, X.KeyPress, c); xtest.fake_input(d, X.KeyRelease, c); d.sync()
tap("Super_L"); time.sleep(1.0); tap("Escape"); time.sleep(0.8)
PY
mark=$(wc -l < "$LOG")
python3 -I "$P/scripts/perf-menu-resize.py" "no popup blur, 500 Hz" 900 498 500 2>&1 | grep "^\["
sleep 1
tail -n +"$((mark+1))" "$LOG" | grep -oE "mdfx (paint|layout).*" | sed -n "3,6p"
cp -a "$P/backup/blur-before-resize-noblur.json" "$BLUR"
python3 -I -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["popup-width"]["value"]=665; d["popup-height"]["value"]=425; json.dump(d,open(p,"w"),indent=4)' "$MENU"
rm -f "$HOME/.cache/mac-dock-fx-debug"
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 12
echo "NOBLUR DONE"
