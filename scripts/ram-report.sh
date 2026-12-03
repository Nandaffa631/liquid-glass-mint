#!/bin/bash
# Read-only RAM snapshot for a fresh boot.
# Run ~2 minutes after login. Writes ~/ram-reports/<timestamp>.txt and prints it.
# No sudo, no sleep, no changes to the system.
set -u

out="$HOME/ram-reports/$(date +%Y%m%d-%H%M%S).txt"
mkdir -p "$HOME/ram-reports"

{
    echo "== ram-report =="
    date -Is
    echo "boot: $(uptime -s)"
    echo "uptime: $(uptime -p)"
    echo

    echo "== free -b =="
    free -b
    echo

    echo "== meminfo =="
    grep -E "^(MemTotal|MemFree|MemAvailable|Buffers|Cached|SwapCached|SwapTotal|SwapFree|AnonPages|Mapped|Shmem|Slab|SReclaimable|SUnreclaim|KReclaimable|Zswap|Zswapped):" /proc/meminfo
    echo

    echo "== swap / zram =="
    swapon --show
    if command -v zramctl >/dev/null 2>&1; then
        zramctl
    else
        echo "zramctl: not installed (no zram)"
    fi
    echo

    echo "== memory pressure =="
    cat /proc/pressure/memory 2>/dev/null || echo "no /proc/pressure/memory"
    echo

    echo "== top 15 by RSS =="
    ps -eo pid,rss,etime,pcpu,pmem,cmd --sort=-rss | head -16
    echo

    pid="$(pgrep -x cinnamon | head -1)"
    if [ -n "$pid" ]; then
        echo "== cinnamon pid $pid =="
        ps -o pid,lstart,etime,rss,vsz,nlwp,pcpu,cmd -p "$pid"
        grep -E "^(Rss|Pss|Pss_Anon|Pss_File|Pss_Shmem|Private_Dirty|Private_Clean|Shared_Clean|Swap|Anonymous):" "/proc/$pid/smaps_rollup" 2>/dev/null
    else
        echo "== cinnamon: not running =="
    fi
    echo

    echo "== user running services =="
    systemctl --user list-units --type=service --state=running --no-pager
    echo

    echo "== enabled user units =="
    systemctl --user list-unit-files --state=enabled --no-pager
    echo

    echo "== system running services =="
    systemctl list-units --type=service --state=running --no-pager | head -50
    echo

    echo "== end =="
} | tee "$out"

echo
echo "saved: $out"
