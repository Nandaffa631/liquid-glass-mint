#!/bin/bash
# Read-only audit for the remaining brief items.
echo "== network =="; ip route show default; nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device 2>/dev/null | head -5
echo "== steam / raceroom =="; pgrep -x steam >/dev/null && echo "steam running" || echo "steam not running"
grep -E '"StateFlags"|"BytesDownloaded"|"BytesToDownload"' ~/.steam/debian-installation/steamapps/appmanifest_211500.acf
tail -3 ~/.steam/debian-installation/logs/content_log.txt 2>/dev/null | cut -c1-160
echo "== audio input =="; wpctl status 2>/dev/null | sed -n '/Audio/,/Video/p' | sed -n '/Sources:/,/Filters:/p' | head -8
wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>&1
echo "== switcher / workspaces =="
for k in alttab-switcher-style alttab-switcher-delay alttab-switcher-show-all-workspaces workspace-osd-visible workspace-osd-duration desktop-effects-workspace; do echo "$k = $(gsettings get org.cinnamon $k 2>&1)"; done
gsettings get org.cinnamon.muffin workspace-cycle 2>/dev/null
echo "== notification daemons =="; busctl --user status org.freedesktop.Notifications 2>/dev/null | grep -E "^PID|^Comm" ; pgrep -a -f "dunst|notify-osd|xfce4-notifyd|mako" || echo "no extra notification daemons"
echo "== display =="; xrandr --current | grep -E " connected|\*|\+" | head -8
echo "== tools =="; for t in mangohud gamescope heroic lutris; do printf '%s: ' $t; command -v $t || echo no; done; flatpak list --app --columns=application 2>/dev/null | grep -iE "heroic|lutris|bottles|mangohud" || echo "no game launchers in flatpak"
echo "== light themes available =="; ls -d ~/.themes/MacTahoe-Light* ~/.local/share/icons/WhiteSur ~/.local/share/icons/WhiteSur-light 2>&1
echo "AUDIT DONE"
