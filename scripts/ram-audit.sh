#!/bin/bash
# Read-only RAM audit. Writes reports/ram-audit.txt.
OUT="$HOME/liquid-glass-project/reports/ram-audit.txt"
exec >"$OUT" 2>&1
echo "== free"; free -m
echo; echo "== meminfo"
grep -E '^(MemTotal|MemFree|MemAvailable|Buffers|Cached|AnonPages|Shmem|Slab|SReclaimable|SUnreclaim|KernelStack|PageTables|VmallocUsed|Percpu|Unevictable|Mlocked|SwapTotal|SwapFree|Zswap|AnonHugePages):' /proc/meminfo
echo; echo "== amdgpu"
for c in /sys/class/drm/card*/device; do
  [ -r "$c/mem_info_gtt_used" ] && echo "$c gtt_used=$(( $(cat $c/mem_info_gtt_used)/1048576 ))MB vram_used=$(( $(cat $c/mem_info_vram_used)/1048576 ))MB"
done
echo; echo "== processes (PSS MB where readable, RSS MB) excluding nothing"
printf "%7s %7s %7s %-10s %s\n" PSS RSS PID USER CMD
for p in /proc/[0-9]*; do
  pid=${p#/proc/}
  rss=$(awk '/^VmRSS/{print $2}' $p/status 2>/dev/null); [ -z "$rss" ] && continue
  pss=$(awk '/^Pss:/{print $2}' $p/smaps_rollup 2>/dev/null)
  u=$(stat -c %U $p 2>/dev/null)
  cmd=$(tr '\0' ' ' <$p/cmdline 2>/dev/null | cut -c1-110); [ -z "$cmd" ] && cmd="[$(cat $p/comm)]"
  printf "%7s %7s %7s %-10s %s\n" "$(( ${pss:-0}/1024 ))" "$((rss/1024))" "$pid" "$u" "$cmd"
done | sort -k2 -rn | head -70
echo; echo "== PSS total by group (user-readable only)"
for p in /proc/[0-9]*; do
  pss=$(awk '/^Pss:/{print $2}' $p/smaps_rollup 2>/dev/null); [ -z "$pss" ] && continue
  cmd=$(tr '\0' ' ' <$p/cmdline 2>/dev/null)
  case "$cmd" in *[Cc]laude*) g=claude;; *firefox*) g=firefox;; *) g=other;; esac
  echo "$g $pss"
done | awk '{s[$1]+=$2} END{for(k in s) printf "%-8s %6d MB\n",k,s[k]/1024}'
echo; echo "== system services running"; systemctl list-units --type=service --state=running --no-legend --no-pager | awk '{print $1}'
echo; echo "== user services running"; systemctl --user list-units --type=service --state=running --no-legend --no-pager | awk '{print $1}'
echo; echo "== timers"; systemctl list-timers --no-legend --no-pager | awk '{print $(NF-1)}'
echo; echo "== user autostart (~/.config/autostart)"; for f in ~/.config/autostart/*.desktop; do echo "$(basename $f): $(grep -m1 '^Exec=' $f) $(grep -iE '^(Hidden|X-GNOME-Autostart-enabled)=' $f | tr '\n' ' ')"; done
echo; echo "== system autostart (/etc/xdg/autostart)"; for f in /etc/xdg/autostart/*.desktop; do b=$(basename $f); ov=""; [ -f ~/.config/autostart/$b ] && ov="(user override)"; echo "$b: $(grep -m1 '^Exec=' $f) $(grep -E '^OnlyShowIn=' $f) $ov"; done
echo; echo "== cinnamon"
for k in enabled-applets enabled-desklets enabled-extensions; do echo "$k: $(gsettings get org.cinnamon $k)"; done
echo "desktop-effects: $(gsettings get org.cinnamon desktop-effects 2>/dev/null)"
echo "nemo show-desktop-icons: $(gsettings get org.nemo.desktop show-desktop-icons 2>/dev/null)"
echo; echo "== zram/swap"; swapon --show 2>/dev/null; cat /proc/sys/vm/swappiness
echo; echo "== uptime"; uptime
echo DONE
