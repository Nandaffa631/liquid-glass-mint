#!/bin/bash
# Stage 39: LocalSend drop widget on the desktop (scripts/glass-localsend-drop), started now and at login.
# Rollback: bash scripts/stage39-localsend-widget.sh --rollback
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"
BIN="$HOME/.local/bin/glass-localsend-drop"
AUTO="$HOME/.config/autostart/glass-localsend-drop.desktop"
if [ "${1:-}" = "--rollback" ]; then
    pkill -f "$BIN" 2>/dev/null || true
    rm -f "$AUTO" "$BIN"
    CUR=$(gsettings get org.cinnamon enabled-extensions)
    gsettings set org.cinnamon enabled-extensions "$(python3 -I -c "import ast,sys; print(str([x for x in ast.literal_eval(sys.argv[1]) if x != sys.argv[2]]))" "$CUR" localsend-drop-raise@liquid-glass)"
    echo "LocalSend widget removed (position file ~/.config/glass-widgets/localsend.json left in place)"; exit 0
fi
install -m 755 "$P/scripts/glass-localsend-drop" "$BIN"
# A first try used a Cinnamon extension (localsend-drop-raise) to lift the widget during drags, but Cinnamon only
# reports drags over its own panels; the widget now watches drags itself (XFixes). Remove that extension if present.
CUR=$(gsettings get org.cinnamon enabled-extensions)
case "$CUR" in *localsend-drop-raise@liquid-glass*) gsettings set org.cinnamon enabled-extensions "$(python3 -I -c "import ast,sys; print(str([x for x in ast.literal_eval(sys.argv[1]) if x != sys.argv[2]]))" "$CUR" localsend-drop-raise@liquid-glass)" ;; esac
rm -rf "$HOME/.local/share/cinnamon/extensions/localsend-drop-raise@liquid-glass"
mkdir -p "$(dirname "$AUTO")"
cat > "$AUTO" <<EOF
[Desktop Entry]
Type=Application
Name=LocalSend drop widget
Comment=Glass widget: drop files to send them with LocalSend (liquid-glass-project)
Exec=$BIN
X-GNOME-Autostart-enabled=true
X-GNOME-Autostart-Delay=4
NoDisplay=true
EOF
pkill -f "$BIN" 2>/dev/null || true
sleep 0.5
nohup "$BIN" >/dev/null 2>&1 &
sleep 2
pgrep -af "$BIN" | head -2
echo STAGE39-OK
