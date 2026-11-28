#!/bin/bash
# Stage 27: Glass Widgets desklet (clock, calendar, system, now playing) on the desktop, top right.
# User level only. Measures Cinnamon's memory before and after.
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"; UUID="glass-widgets@liquid-glass"
BK="$P/backup/stage27-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
cp -a "$HOME/.themes/LiquidGlass-Dark/cinnamon/cinnamon.css" "$BK/LiquidGlass-Dark.css"
cp -a "$HOME/.themes/LiquidGlass-Light/cinnamon/cinnamon.css" "$BK/LiquidGlass-Light.css"
echo "enabled-desklets $(gsettings get org.cinnamon enabled-desklets)" > "$BK/gsettings.txt"
echo "next-desklet-id $(gsettings get org.cinnamon next-desklet-id)" >> "$BK/gsettings.txt"
cpid=$(pgrep -x cinnamon); rss() { awk '/^VmRSS/{print int($2/1024)" MiB"}' /proc/$(pgrep -x cinnamon)/status; }
echo "cinnamon RSS before: $(rss)"

echo "== install desklet"
rm -rf "$HOME/.local/share/cinnamon/desklets/$UUID"
mkdir -p "$HOME/.local/share/cinnamon/desklets"
cp -r "$P/desklets/$UUID" "$HOME/.local/share/cinnamon/desklets/"
# one instance per widget kind: per-instance settings files made from the schema
python3 -I - "$P/desklets/$UUID/settings-schema.json" "$HOME/.config/cinnamon/spices/$UUID" <<'EOF'
import json, os, sys
schema = json.load(open(sys.argv[1])); out = sys.argv[2]; os.makedirs(out, exist_ok=True)
for inst, kind in ((1, 'clock'), (2, 'calendar'), (3, 'system'), (4, 'music')):
    d = json.loads(json.dumps(schema))
    for k, v in d.items():
        v['value'] = v.get('default')
    d['kind']['value'] = kind
    json.dump(d, open(os.path.join(out, f'{inst}.json'), 'w'), indent=4)
    print('  instance', inst, kind)
EOF

echo "== themes"
for M in Dark Light; do
    NEW="$HOME/.themes/LiquidGlass-$M"
    rm -rf "$NEW/cinnamon"; cp -a "$HOME/.themes/MacTahoe-$M/cinnamon" "$NEW/cinnamon"
    cat "$P/theme/liquidglass-overrides.css" >> "$NEW/cinnamon/cinnamon.css"
    [ "$M" = Light ] && cat "$P/theme/liquidglass-overrides-light.css" >> "$NEW/cinnamon/cinnamon.css"
    echo "  rebuilt LiquidGlass-$M"
done

echo "== place widgets (right column, below the top bar)"
X=1040
gsettings set org.cinnamon enabled-desklets "['$UUID:1:$X:48', '$UUID:2:$X:173', '$UUID:3:$X:383', '$UUID:4:$X:565']"
gsettings set org.cinnamon next-desklet-id 5
gsettings get org.cinnamon enabled-desklets

MARK=$(wc -l < "$HOME/.xsession-errors")
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 14
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
echo "cinnamon RSS after:  $(rss)"
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "JS ERROR|glass-widgets|desklet" | grep -v compiz | tail -8 || true

echo "== screenshot of the desktop (show desktop, shoot, show windows again)"
python3 -I - "$P/screenshots/stage27-widgets.png" <<'EOF'
import subprocess, sys, time
from Xlib import display, X, XK
from Xlib.ext import xtest
d = display.Display()
def key(n, down): xtest.fake_input(d, X.KeyPress if down else X.KeyRelease, d.keysym_to_keycode(XK.string_to_keysym(n))); d.sync()
def superd(): key('Super_L', True); key('d', True); key('d', False); key('Super_L', False)
superd(); time.sleep(1.5)
subprocess.run(['gnome-screenshot', '-f', sys.argv[1]], stderr=subprocess.DEVNULL)
superd(); time.sleep(0.5)
print('  screenshot done')
EOF
echo "backup: $BK"
echo "STAGE27 DONE"
