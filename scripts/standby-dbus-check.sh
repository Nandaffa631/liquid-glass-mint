#!/bin/bash
# Read-only: which session D-Bus services exist for idle inhibit / screensaver state.
{
busctl --user list --no-pager 2>/dev/null | grep -iE "screensaver|SessionManager" | cut -c1-60
gdbus call --session --dest org.gnome.SessionManager --object-path /org/gnome/SessionManager --method org.gnome.SessionManager.IsInhibited 8
gdbus call --session --dest org.gnome.SessionManager --object-path /org/gnome/SessionManager --method org.gnome.SessionManager.GetInhibitors
gdbus introspect --session --dest org.cinnamon.ScreenSaver --object-path /org/cinnamon/ScreenSaver | grep -E "method|signal"
echo DBUS DONE
} > "$HOME/liquid-glass-project/reports/standby-dbus.txt" 2>&1
