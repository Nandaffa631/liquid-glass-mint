#!/bin/bash
# Read-only: did the after-wake GPU fan hook run at 15:16:33? And the fan now.
{
journalctl --no-pager -o short-iso --since "2026-11-28 15:16:15" --until "2026-11-28 15:17:30" 2>/dev/null | grep -iE "system-sleep|systemd-sleep|liquid-glass|hook|gpu-fan" | head -15
H=$(for h in /sys/class/drm/card*/device/hwmon/hwmon*; do [ "$(cat $h/name)" = amdgpu ] && echo $h; done)
echo "now: fan $(cat $H/fan1_input) rpm, pwm1 $(cat $H/pwm1), mode $(cat $H/pwm1_enable), GPU $(( $(cat $H/temp1_input)/1000 )) C"
echo DONE
} > "$HOME/liquid-glass-project/reports/fan-hook-check.txt" 2>&1
