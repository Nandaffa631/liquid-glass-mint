#!/bin/bash
# Stage 13b: menus were too see-through (text behind them showed through). More blur + a bit more tint.
# Then show a test notification and a volume OSD (volume is put back exactly) to check their glass.
set -euo pipefail
P="$HOME/liquid-glass-project"
BLUR="$HOME/.config/cinnamon/spices/BlurCinnamon@klangman/BlurCinnamon@klangman.json"
python3 -I - "$BLUR" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
for k, v in {"popup-radius": 22}.items():
    print(f"  {k}: {d[k]['value']} -> {v}"); d[k]["value"] = v
json.dump(d, open(p, "w"), indent=4)
EOF
NEW="$HOME/.themes/LiquidGlass-Dark"
rm -rf "$NEW/cinnamon"; cp -a "$HOME/.themes/MacTahoe-Dark/cinnamon" "$NEW/cinnamon"
cat "$P/theme/liquidglass-overrides.css" >> "$NEW/cinnamon/cinnamon.css"
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false || true
sleep 12
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
grep "JS ERROR" "$HOME/.xsession-errors" | tail -3 || true
python3 -I "$P/scripts/test-super-space.py" "$P/screenshots/stage13b-menu.png" || true
sleep 1
notify-send -a "Liquid Glass" "Liquid Glass" "Test notification: menus, OSD and notifications now share the dock's glass." || true
sleep 1.5
gnome-screenshot -f "$P/screenshots/stage13b-notification.png" 2>/dev/null || true
# volume OSD: one step up and straight back down, so the volume ends where it was
VOL_BEFORE="$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || true)"
python3 -I - <<'EOF'
import time
from Xlib import display, X, XK
from Xlib.ext import xtest
d = display.Display()
def tap(name):
    code = d.keysym_to_keycode(XK.string_to_keysym(name))
    xtest.fake_input(d, X.KeyPress, code); xtest.fake_input(d, X.KeyRelease, code); d.sync()
tap("XF86AudioRaiseVolume"); time.sleep(0.6)
EOF
gnome-screenshot -f "$P/screenshots/stage13b-osd.png" 2>/dev/null || true
python3 -I - <<'EOF'
from Xlib import display, X, XK
from Xlib.ext import xtest
d = display.Display()
code = d.keysym_to_keycode(XK.string_to_keysym("XF86AudioLowerVolume"))
xtest.fake_input(d, X.KeyPress, code); xtest.fake_input(d, X.KeyRelease, code); d.sync()
EOF
sleep 0.5
echo "volume before: $VOL_BEFORE"
echo "volume after : $(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || true)"
echo "STAGE 13b DONE"
