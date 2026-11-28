#!/bin/bash
# Stage 14: Liquid Glass lock screen (cinnamon-screensaver), user level.
#  - ~/.config/gtk-3.0/gtk.css with rules scoped to .csstage (the screensaver stage only)
#  - clock/date/message fonts -> Inter Display (macOS-like large time)
#  - restart the screensaver daemon so it reads the CSS, and make sure it is running again
# Test at the end locks the screen (the user is away; unlocking needs their own password).
set -euo pipefail
P="$HOME/liquid-glass-project"
BK="$P/backup/stage14-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
gsettings list-recursively org.cinnamon.desktop.screensaver > "$BK/screensaver-settings.txt"
[ -f "$HOME/.config/gtk-3.0/gtk.css" ] && cp -a "$HOME/.config/gtk-3.0/gtk.css" "$BK/" || echo "(no previous gtk.css)" > "$BK/no-gtk.css.txt"

mkdir -p "$HOME/.config/gtk-3.0"
cp "$P/theme/lockscreen-gtk.css" "$HOME/.config/gtk-3.0/gtk.css"
gsettings set org.cinnamon.desktop.screensaver font-time 'Inter Display SemiBold 72'
gsettings set org.cinnamon.desktop.screensaver font-date 'Inter Display Medium 20'
gsettings set org.cinnamon.desktop.screensaver font-message 'Inter Display 14'
gsettings list-recursively org.cinnamon.desktop.screensaver | grep font

echo "== restart screensaver daemon =="
pgrep -a cinnamon-screen | head -3 || true
cinnamon-screensaver-command --exit 2>/dev/null || true
for i in $(seq 1 10); do pgrep -x cinnamon-screen >/dev/null || pgrep -f "cinnamon-screensaver-main" >/dev/null || break; sleep 1; done
setsid nohup cinnamon-screensaver >/dev/null 2>&1 < /dev/null &
for i in $(seq 1 15); do cinnamon-screensaver-command -q >/dev/null 2>&1 && break; sleep 1; done
echo "screensaver: $(cinnamon-screensaver-command -q 2>&1 | head -1)"
pgrep -a cinnamon-screen | head -3 || true
echo "Backup: $BK"
echo "STAGE 14 INSTALL DONE"
