#!/bin/bash
# Stage 31: Windows-style shortcuts.
#   gsettings remaps (below) + extension windows-keys@liquid-glass for the ones that need code.
# Rollback: bash scripts/stage31-windows-keys.sh --rollback <backup dir>
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"
UUID="windows-keys@liquid-glass"
SP="$HOME/.config/cinnamon/spices"
MK=org.cinnamon.desktop.keybindings.media-keys
WM=org.cinnamon.desktop.keybindings.wm
KB=org.cinnamon.desktop.keybindings

reload() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon \
    --method org.Cinnamon.ReloadXlet "$1" APPLET >/dev/null; }

edit_list() {
python3 -I - "$1" "$2" "$(gsettings get org.cinnamon enabled-extensions)" <<'EOF'
import ast, sys
op, uuid, cur = sys.argv[1], sys.argv[2], sys.argv[3]
lst = [] if cur.strip() in ("@as []", "[]") else ast.literal_eval(cur)
if op == "add" and uuid not in lst: lst.append(uuid)
if op == "remove": lst = [x for x in lst if x != uuid]
print(str(lst))
EOF
}

set_applet_key() {  # file key value
python3 -I - "$1" "$2" "$3" <<'EOF'
import json, sys
p, k, v = sys.argv[1:4]
d = json.load(open(p)); print(f"  {p.split('/')[-2]} {k}: {d[k]['value']!r} -> {v!r}")
d[k]["value"] = v; json.dump(d, open(p, "w"), indent=4)
EOF
}

if [ "${1:-}" = "--rollback" ]; then
    BK="${2:?give the backup dir}"
    gsettings set org.cinnamon enabled-extensions "$(edit_list remove "$UUID")"
    dconf load /org/cinnamon/desktop/keybindings/ < "$BK/keybindings.dconf"
    cp -p "$BK/menu-0.json" "$SP/menu@cinnamon.org/0.json"
    cp -p "$BK/sound.json" "$SP/sound@cinnamon.org/sound@cinnamon.org.json"
    reload menu@cinnamon.org; reload sound@cinnamon.org
    echo "Stage 31 rolled back"; exit 0
fi

BK="$P/backup/stage31-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK"
dconf dump /org/cinnamon/desktop/keybindings/ > "$BK/keybindings.dconf"
cp -p "$SP/menu@cinnamon.org/0.json" "$BK/menu-0.json"
cp -p "$SP/sound@cinnamon.org/sound@cinnamon.org.json" "$BK/sound.json"
gsettings get org.cinnamon enabled-extensions > "$BK/enabled-extensions.txt"
echo "backup: $BK"

echo "== screenshots"
gsettings set $MK area-screenshot-clip   "['<Control><Shift>Print', '<Shift><Super>s', 'Print']"  # Win+Shift+S, PrtSc: area -> clipboard
gsettings set $MK screenshot             "['<Super>Print']"                                       # Win+PrtSc: full screen -> file
gsettings set $MK window-screenshot-clip "['<Control><Alt>Print', '<Alt>Print']"                  # Alt+PrtSc: window -> clipboard
gsettings set $MK window-screenshot      "['<Alt><Super>Print']"                                  # Win+Alt+PrtSc: window -> file
echo "== lock, run, widgets, record"
gsettings set $MK screensaver "['<Control><Alt>l', 'XF86ScreenSaver', '<Super>l']"               # Win+L
gsettings set $KB looking-glass-keybinding "['<Alt><Super>l']"                                    # was Super+L
gsettings set $KB show-desklets "['<Super>w']"                                                    # Win+W widgets (was Super+S)
gsettings set $WM panel-run-dialog "['<Alt>F2', '<Super>r']"                                     # Win+R
gsettings set $WM toggle-recording "['<Control><Shift><Alt>r', '<Alt><Super>r']"                 # Win+Alt+R
echo "== windows and desktops"
gsettings set $WM push-tile-up "[]"
gsettings set $WM push-tile-down "[]"                                    # Super+Down handled by the extension
gsettings set $WM maximize "['<Super>Up']"                               # Win+Up
gsettings set $WM move-to-monitor-up "[]"
gsettings set $WM maximize-vertically "['<Super><Shift>Up']"             # Win+Shift+Up
gsettings set $WM switch-to-workspace-down "['<Control><Alt>Down', '<Super>Tab']"           # Win+Tab: all windows
gsettings set $WM switch-to-workspace-left "['<Control><Alt>Left', '<Control><Super>Left']"  # Ctrl+Win+Left
gsettings set $WM switch-to-workspace-right "['<Control><Alt>Right', '<Control><Super>Right']"
echo "== applets"
set_applet_key "$SP/sound@cinnamon.org/sound@cinnamon.org.json" keyOpen ""                    # freed Super+Shift+S
set_applet_key "$SP/menu@cinnamon.org/0.json" overlay-key "Super_L::Super_R::<Super>space::<Super>s"  # Win+S search
reload sound@cinnamon.org; reload menu@cinnamon.org

echo "== extension"
mkdir -p "$HOME/.local/share/cinnamon/extensions/$UUID"
cp -a "$P/extensions/$UUID/." "$HOME/.local/share/cinnamon/extensions/$UUID/"
gsettings set org.cinnamon enabled-extensions "$(edit_list add "$UUID")"
echo "enabled-extensions: $(gsettings get org.cinnamon enabled-extensions)"
echo STAGE31-OK
