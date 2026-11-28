#!/bin/bash
# Read-only: errors after the 14:54 resume (GPU, USB, network) and current state.
{
journalctl --no-pager -o short-iso --since "2026-11-28 14:54:14" 2>/dev/null | grep -iE "amdgpu.*(error|fail|timeout|reset)|usb.*(error|fail)|xhci.*(error|fail)|NetworkManager.*(state is now|connected)|cinnamon.*(crash|error)|segfault" | head -20
echo "== now"; nmcli -t -f DEVICE,STATE,CONNECTION device | head -4; pgrep -x cinnamon >/dev/null && echo "cinnamon running"; pgrep -f bin/glass-idle >/dev/null && echo "glass-idle running"
ls /sys/class/scsi_disk/; echo DONE
} > "$HOME/liquid-glass-project/reports/resume-check.txt" 2>&1
