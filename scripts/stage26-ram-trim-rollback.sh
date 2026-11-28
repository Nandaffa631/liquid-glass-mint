#!/bin/bash
# Undo Stage 26: turn the trimmed services and autostarts back on.
set -u
sudo systemctl enable --now cups.service cups-browsed.service touchegg.service ModemManager.service kerneloops.service
for f in blueman.desktop mintreport.desktop org.gnome.Evolution-alarm-notify.desktop print-applet.desktop warpinator-autostart.desktop sticky.desktop; do
    [ -f "$HOME/.config/autostart/$f" ] && grep -q '^Hidden=true' "$HOME/.config/autostart/$f" && rm -f "$HOME/.config/autostart/$f" && echo "autostart restored: $f"
done
systemctl --user unmask obex.service
echo "Rollback done. Log out and in again for the session autostarts."
