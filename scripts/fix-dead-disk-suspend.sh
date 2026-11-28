#!/bin/bash
# Fix: suspend (sleep) is aborted by a broken disk.
# The Seagate ST9500325AS on SATA (sda) reports 0 sectors and fails "Synchronize Cache" with
# "Aborted Command" whenever the PC goes to sleep, so the kernel cancels every suspend.
# This makes Linux ignore exactly that disk model (it holds nothing readable: 0 bytes, no partitions).
#   1. udev rule: remove the disk from the system as soon as it appears (also after every boot)
#   2. remove it now
#   3. test sleep for 20 s with an automatic wake-up (rtcwake), then show the result
# Undo: sudo rm /etc/udev/rules.d/90-liquid-glass-ignore-dead-disk.rules  (and reboot)
# Run as your normal user; it asks for your sudo password itself.
set -eu
RULE=/etc/udev/rules.d/90-liquid-glass-ignore-dead-disk.rules
MODEL="ST9500325AS"

echo "== the disk =="
dev=""
for d in /sys/class/scsi_device/*; do
    m=$(cat "$d/device/model" 2>/dev/null | xargs)
    if [ "$m" = "$MODEL" ]; then dev="$d"; fi
done
if [ -n "$dev" ]; then
    blk=$(ls "$dev/device/block" 2>/dev/null)
    echo "found: $(basename "$dev") -> /dev/$blk  model=$MODEL  size=$(lsblk -dno SIZE /dev/$blk 2>/dev/null)"
else
    echo "the $MODEL disk is not present (already removed?)"
fi

echo "== 1. udev rule =="
sudo tee "$RULE" >/dev/null <<EOF
# liquid-glass-project: the Seagate $MODEL reports 0 sectors and fails "Synchronize Cache",
# which aborts every suspend. Remove it from the system as soon as it appears.
# Delete this file (and reboot) to undo.
ACTION=="add", SUBSYSTEM=="scsi", ENV{DEVTYPE}=="scsi_device", ATTR{model}=="$MODEL*", ATTR{delete}="1"
EOF
cat "$RULE"
sudo udevadm control --reload

echo "== 2. remove it now =="
if [ -n "$dev" ]; then
    echo 1 | sudo tee "$dev/device/delete" >/dev/null
    sleep 1
    [ -e "$dev" ] && echo "still present?!" || echo "removed"
fi

echo "== 3. test: sleep 20 s, wake up automatically =="
echo "(the screen goes dark; the PC wakes by itself in about 20 s, then the lock screen shows)"
sleep 2
START=$(date '+%Y-%m-%d %H:%M:%S')
sudo rtcwake -m mem -s 20 || true
sleep 3
echo "== result =="
journalctl --no-pager -o short-iso --since "$START" 2>/dev/null \
    | grep -E "PM: suspend (entry|exit)|failed to suspend|Some devices failed|ACPI: PM: Low-level resume|Failed to put system to sleep" | head -10
if journalctl --no-pager --since "$START" 2>/dev/null | grep -q "Some devices failed to suspend"; then
    echo "RESULT: sleep was still aborted (see above)"
else
    echo "RESULT: the PC really slept and woke up again"
fi
echo "FIX DONE"
