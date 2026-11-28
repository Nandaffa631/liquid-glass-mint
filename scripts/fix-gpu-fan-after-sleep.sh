#!/bin/bash
# Fix: GPU fan near full speed after waking from sleep (RX 580 / amdgpu).
#  1. show the fan now   2. re-arm automatic fan control now, show the fan again
#  3. install the after-wake hook   4. test: 20 s sleep with automatic wake, show the fan after the hook ran
# Undo: sudo rm /usr/lib/systemd/system-sleep/liquid-glass-gpu-fan
# Run as your normal user; it asks for your sudo password itself.
set -eu
P="$HOME/liquid-glass-project"
HOOK=/usr/lib/systemd/system-sleep/liquid-glass-gpu-fan
H=""
for h in /sys/class/drm/card*/device/hwmon/hwmon*; do [ "$(cat "$h/name")" = amdgpu ] && H="$h"; done
[ -n "$H" ] || { echo "no amdgpu hwmon found"; exit 1; }
fan() { echo "  fan $(cat "$H/fan1_input") rpm (max $(cat "$H/fan1_max")), mode $(cat "$H/pwm1_enable") (2 = automatic), GPU $(( $(cat "$H/temp1_input") / 1000 )) C"; }

echo "== 1. now"; fan
echo "== 2. re-arm automatic fan control"
sudo sh -c "echo 1 > '$H/pwm1_enable'; echo 90 > '$H/pwm1'; sleep 1; echo 2 > '$H/pwm1_enable'"
for i in 3 6 10; do sleep 3; echo " after ${i}s:"; fan; done

echo "== 3. install the after-wake hook"
sudo install -m 755 -o root -g root "$P/scripts/liquid-glass-gpu-fan.sleep-hook" "$HOOK"
ls -l "$HOOK"

echo "== 4. test: sleep 20 s, wake up automatically"
sleep 2
START=$(date '+%Y-%m-%d %H:%M:%S')
sudo rtcwake -m mem -s 20 || true
echo " right after waking:"; fan
sleep 8
echo " 8 s later (hook has run):"; fan
journalctl --no-pager --since "$START" 2>/dev/null | grep -E "liquid-glass-gpu-fan|PM: suspend (entry|exit)|Some devices failed" | tail -5
echo "FAN FIX DONE"
