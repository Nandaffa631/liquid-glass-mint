#!/bin/bash
# Stage 4: slim glass top bar + centered floating dock (Centered Cinnamon Dock 1.2, reviewed).
# User-level only, no sudo. Applet instance IDs are kept, so each applet keeps its own settings.
set -euo pipefail
P="$HOME/liquid-glass-project"; S="$P/scripts"
UUID="centered-cinnamon-dock@mostlynick3"
EXT="$HOME/.local/share/cinnamon/extensions"
SRC="/tmp/claude-1000/ccdock"
BK="$P/backup/stage4-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK" "$P/downloads"

echo "== Backup: full Cinnamon settings right before this stage =="
dconf dump /org/cinnamon/ > "$BK/dconf-org-cinnamon.ini"
for k in panels-enabled panels-height panels-autohide enabled-applets enabled-extensions panel-zone-icon-sizes panel-zone-symbolic-icon-sizes panel-zone-text-sizes; do
  echo "$k = $(gsettings get org.cinnamon $k)"; done | tee "$BK/panel-settings-readable.txt"

echo "== Save reviewed download, install extension files =="
cp -a "$SRC/dock.zip" "$P/downloads/$UUID-1.2.zip"
[ -e "$EXT/$UUID" ] && mv "$EXT/$UUID" "$BK/$UUID-previous"
cp -a "$SRC/x/$UUID" "$EXT/$UUID"
python3 -I "$S/dock-settings.py"

echo "== Panels: 1 = bottom dock (50 px), 2 = top bar (28 px); Cinnamon auto-hide off (the dock handles hiding) =="
gsettings set org.cinnamon panels-enabled "['1:0:bottom', '2:0:top']"
gsettings set org.cinnamon panels-height "['1:50', '2:28']"
gsettings set org.cinnamon panels-autohide "['1:false', '2:false']"
gsettings set org.cinnamon panel-zone-symbolic-icon-sizes '[{"panelId": 1, "left": 36, "center": 36, "right": 16}, {"panelId": 2, "left": 18, "center": 16, "right": 16}]'

echo "== Applets: same instance IDs, new positions (separator removed; its settings file is kept) =="
gsettings set org.cinnamon enabled-applets "[
 'panel2:left:0:menu@cinnamon.org:0',
 'panel2:center:0:calendar@cinnamon.org:13',
 'panel2:right:0:xapp-status@cinnamon.org:4',
 'panel2:right:1:systray@cinnamon.org:3',
 'panel2:right:2:xrandr@cinnamon.org:16',
 'panel2:right:3:network@cinnamon.org:10',
 'panel2:right:4:sound@cinnamon.org:11',
 'panel2:right:5:notifications@cinnamon.org:5',
 'panel2:right:6:cornerbar@cinnamon.org:15',
 'panel1:center:0:grouped-window-list@cinnamon.org:2'
]"
sleep 3

echo "== Enable the dock extension (Blur Cinnamon stays on) =="
gsettings set org.cinnamon enabled-extensions "['BlurCinnamon@klangman', '$UUID']"
sleep 6

echo "== Health check =="
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
echo "extensions: $(gsettings get org.cinnamon enabled-extensions)"
echo "panels:     $(gsettings get org.cinnamon panels-enabled)"
grep -E "JS ERROR|$UUID|BlurCinnamon|Trace" "$HOME/.xsession-errors" | tail -8
gnome-screenshot -f "$P/screenshots/stage4-after.png" 2>/dev/null || true
echo "Backup: $BK"
echo "Rollback: gsettings set org.cinnamon enabled-extensions \"['BlurCinnamon@klangman']\"; dconf load /org/cinnamon/ < $BK/dconf-org-cinnamon.ini"
echo "STAGE 4 DONE"
