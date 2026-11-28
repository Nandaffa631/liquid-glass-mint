#!/bin/bash
# Read-only: screensaver state, idle GPU load (30 s), VRAM, top CPU users, and lock-screen settings.
echo "screensaver: $(cinnamon-screensaver-command -q 2>/dev/null | head -1)"
echo "idle for: $(( $(xprintidle 2>/dev/null || echo 0) / 1000 )) s (xprintidle)"
s=0; mx=0
for i in $(seq 1 30); do v=$(cat /sys/class/drm/card1/device/gpu_busy_percent); s=$((s+v)); [ "$v" -gt "$mx" ] && mx=$v; sleep 1; done
echo "GPU busy 30 s: avg $((s/30)) %, max $mx %"
echo "VRAM used: $(( $(cat /sys/class/drm/card1/device/mem_info_vram_used) / 1048576 )) MiB"
echo "-- top CPU (instant, 2 samples) --"
top -b -n 2 -d 2 -o %CPU | awk '/^top -/{n++} n==2' | sed -n '7,14p'
echo "cinnamon RSS: $(ps -o rss= -C cinnamon | awk '{printf "%d MiB", $1/1024}')"
echo "-- lock screen settings --"
gsettings list-recursively org.cinnamon.desktop.screensaver | sort
ls /usr/share/cinnamon-screensaver/ | head -30
echo "MEASURE DONE"
