#!/bin/bash
# Read-only: system (non-user) processes by RSS, and the user's apps by PSS, to separate "desktop" from "apps".
{
echo "== system processes by RSS (MiB)"
for p in /proc/[0-9]*; do u=$(stat -c %U $p 2>/dev/null); [ "$u" = "$USER" ] && continue
  r=$(awk '/^VmRSS:/{print $2}' $p/status 2>/dev/null); [ -n "$r" ] && [ "$r" -gt 0 ] && printf '%6d %-14s %s\n' $((r/1024)) "$u" "$(cat $p/comm)"; done | sort -rn | head -25
echo "== system RSS total"; for p in /proc/[0-9]*; do u=$(stat -c %U $p 2>/dev/null); [ "$u" = "$USER" ] && continue; awk '/^VmRSS:/{print $2}' $p/status 2>/dev/null; done | awk '{s+=$1} END{print int(s/1024) " MiB"}'
echo "== user PSS: apps vs desktop"
for p in /proc/[0-9]*; do pss=$(awk '/^Pss:/{print $2}' $p/smaps_rollup 2>/dev/null); [ -n "$pss" ] || continue
  c=$(tr '\0' ' ' < $p/cmdline); case "$c" in *firefox*) k=firefox;; *claude*|*Claude*) k=claude;; *) k=desktop;; esac; echo "$k $pss"; done \
  | awk '{a[$1]+=$2} END{for(k in a) printf "%-8s %6d MiB\n", k, a[k]/1024}'
grep -E "Slab|SUnreclaim|AnonPages" /proc/meminfo
echo DONE
} > "$HOME/liquid-glass-project/reports/${RAM_OUT:-ram-audit2.txt}" 2>&1
