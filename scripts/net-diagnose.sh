#!/bin/bash
# Read-only network check: why do Steam content servers resolve to fd00:aa:bb:... addresses?
H=cache4-sgp1.steamcontent.com
echo "== resolv.conf =="; grep -v '^#' /etc/resolv.conf
echo "== resolvectl =="; resolvectl status 2>/dev/null | grep -E "Link|Current DNS|DNS Servers|DNSSEC|Protocols" | head -20
echo "== lookups of $H =="
getent ahosts $H | head -6
resolvectl query $H 2>/dev/null | head -6
echo "== IPv6 addresses / default routes =="
ip -6 addr show scope global | grep -E "inet6|^[0-9]" | head -10
ip -6 route show default; ip route show default
echo "== VPN / tunnel interfaces =="; ip -br link | grep -iE "tun|wg|warp|tailscale|zt|proton|nord" || echo "none"
echo "== HTTP test over IPv4 vs IPv6 (headers only) =="
curl -4 -sS -m 10 -o /dev/null -w "IPv4: %{http_code} via %{remote_ip}\n" "http://$H/depot/" || true
curl -6 -sS -m 10 -o /dev/null -w "IPv6: %{http_code} via %{remote_ip}\n" "http://$H/depot/" || true
echo "NET DONE"
