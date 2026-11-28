#!/bin/bash
# Read-only: what happened around the last suspend attempts today.
{
echo "== sleep-related journal (today)"
journalctl --no-pager -o short-iso --since today 2>/dev/null | grep -iE "suspend|sleep|PM: |ACPI: Waking|wake|resume|inhibit|logind|systemd-sleep|amdgpu.*(fail|error)|freez" | grep -viE "glass-idle|Registering" | tail -60
echo "== inhibitors"
systemd-inhibit --list --no-pager 2>&1 | head -20
echo "== mem_sleep"; cat /sys/power/mem_sleep
echo "== wakeup counts"; grep -H . /sys/power/wakeup_count 2>/dev/null
echo "DONE"
} > "$HOME/liquid-glass-project/reports/suspend-diagnose.txt" 2>&1
