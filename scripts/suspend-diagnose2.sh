#!/bin/bash
# Read-only: kernel messages about the 0-byte disk on ata2, and who holds the session's sleep inhibitor.
{
echo "== ata2 / sda kernel messages (this boot)"
journalctl -k -b --no-pager -o short-iso 2>/dev/null | grep -E "ata2|sda|1:0:0:0" | head -25
echo "== session inhibitors"
for o in $(gdbus call --session --dest org.gnome.SessionManager --object-path /org/gnome/SessionManager --method org.gnome.SessionManager.GetInhibitors | grep -o "/org/gnome/SessionManager/Inhibitor[0-9]*"); do
  echo "$o app=$(gdbus call --session --dest org.gnome.SessionManager --object-path $o --method org.gnome.SessionManager.Inhibitor.GetAppId) flags=$(gdbus call --session --dest org.gnome.SessionManager --object-path $o --method org.gnome.SessionManager.Inhibitor.GetFlags) reason=$(gdbus call --session --dest org.gnome.SessionManager --object-path $o --method org.gnome.SessionManager.Inhibitor.GetReason)"
done
echo DONE
} > "$HOME/liquid-glass-project/reports/suspend-diagnose2.txt" 2>&1
