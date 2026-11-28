#!/bin/bash
# Stage 28b: Widgets editor app (like Downloader: command, menu entry, icon, pinned on the dock) and the
# desklet update (no dragging on the desktop, "Edit widgets..." in its right-click menu).
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"; A="$P/apps/glass-widgets-editor"; UUID="glass-widgets@liquid-glass"
BK="$P/backup/stage28b-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
for f in "$HOME"/.config/cinnamon/spices/grouped-window-list@cinnamon.org/*.json; do cp -a "$f" "$BK/"; done

install -m 755 "$A/glass-widgets-editor" "$HOME/.local/bin/glass-widgets-editor"
mkdir -p "$HOME/.local/share/glass-widgets" "$HOME/.local/share/icons/hicolor/scalable/apps"
install -m 644 "$A/editor.html" "$HOME/.local/share/glass-widgets/editor.html"
install -m 644 "$A/glass-widgets.svg" "$HOME/.local/share/icons/hicolor/scalable/apps/glass-widgets.svg"
sed "s|^Exec=glass-widgets-editor|Exec=$HOME/.local/bin/glass-widgets-editor|" "$A/glass-widgets-editor.desktop" \
    > "$HOME/.local/share/applications/glass-widgets-editor.desktop"
gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" >/dev/null 2>&1 || true
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true

# pin on the dock next to the other apps (same way Downloader's installer does it)
for f in "$HOME"/.config/cinnamon/spices/grouped-window-list@cinnamon.org/*.json; do
python3 -I - "$f" <<'EOF'
import json, sys
f = sys.argv[1]; d = json.load(open(f))
pins = d.get("pinned-apps", {}).get("value")
if isinstance(pins, list) and "glass-widgets-editor.desktop" not in pins:
    pins.append("glass-widgets-editor.desktop")
    json.dump(d, open(f, "w"), indent=4)
    print("pinned in", f)
EOF
done

rm -rf "$HOME/.local/share/cinnamon/desklets/$UUID"; cp -r "$P/desklets/$UUID" "$HOME/.local/share/cinnamon/desklets/"
MARK=$(wc -l < "$HOME/.xsession-errors")
dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false; sleep 14
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
tail -n +"$((MARK+1))" "$HOME/.xsession-errors" | grep -E "JS ERROR|glass-widgets" | grep -v compiz | tail -5 || true

"$HOME/.local/bin/glass-widgets-editor" >/dev/null 2>&1 &
sleep 4
gnome-screenshot -w -f "$P/screenshots/stage28b-editor.png" 2>/dev/null || gnome-screenshot -f "$P/screenshots/stage28b-editor.png"
wmctrl -lG | grep -E " Widgets$" || true
echo "backup: $BK"
echo "STAGE28B DONE"
