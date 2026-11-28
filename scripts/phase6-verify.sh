#!/bin/bash
# Phase 6: final read-only verification. Changes nothing; writes a report to reports/.
set -u
P="$HOME/liquid-glass-project"; mkdir -p "$P/reports"
R="$P/reports/phase6-verify-$(date +%Y%m%d-%H%M%S).txt"
exec > >(tee "$R") 2>&1
ok()   { echo "  [OK]   $*"; }
bad()  { echo "  [FAIL] $*"; }
note() { echo "  [NOTE] $*"; }

echo "== 1. Desktop session =="
CPID=$(pgrep -x cinnamon)
[ -n "$CPID" ] && ok "cinnamon running (PID $CPID, up $(ps -o etime= -p "$CPID" | tr -d ' '))" || bad "cinnamon not running"
echo "  session: $XDG_SESSION_TYPE / $XDG_CURRENT_DESKTOP"
n=$(coredumpctl list --since "-3h" --no-pager 2>/dev/null | grep -c cinnamon); n=${n:-0}
[ "$n" = 0 ] && ok "no Cinnamon crashes in the last 3 h" || note "$n Cinnamon crash report(s) in the last 3 h (one known: 18:28 compiz/UPower, fixed)"
since=$(ps -o lstart= -p "$CPID" 2>/dev/null)
js=$(grep -c "JS ERROR" "$HOME/.xsession-errors" 2>/dev/null); echo "  JS ERROR lines in whole session log: ${js:-0}"
grep "JS ERROR" "$HOME/.xsession-errors" 2>/dev/null | grep -iE "mac-dock-fx|control-center|centered-cinnamon-dock|BlurCinnamon|RoundedCorners" | tail -5 | sed 's/^/    /'

echo; echo "== 2. Look (settings that make up Liquid Glass) =="
echo "  extensions: $(gsettings get org.cinnamon enabled-extensions)"
for u in BlurCinnamon@klangman centered-cinnamon-dock@mostlynick3 compiz-windows-effect@hermes83.github.com RoundedCorners@klangman mac-dock-fx@liquid-glass; do
  gsettings get org.cinnamon enabled-extensions | grep -q "$u" && ok "$u enabled" || bad "$u NOT enabled"
done
gsettings get org.cinnamon enabled-applets | grep -q "control-center@liquid-glass" && ok "Control Center applet on top bar" || bad "Control Center applet missing"
echo "  cinnamon theme: $(gsettings get org.cinnamon.theme name)  wm theme: $(gsettings get org.cinnamon.desktop.wm.preferences theme)"
echo "  gtk theme: $(gsettings get org.cinnamon.desktop.interface gtk-theme)  icons: $(gsettings get org.cinnamon.desktop.interface icon-theme)"
echo "  panels: $(gsettings get org.cinnamon panels-enabled)  heights: $(gsettings get org.cinnamon panels-height)"
[ -d "$HOME/.themes/LiquidGlass-Dark" ] && ok "LiquidGlass-Dark theme present" || bad "LiquidGlass-Dark theme missing"
[ -d "$HOME/.themes/LiquidGlass-Light" ] && ok "LiquidGlass-Light theme present" || bad "LiquidGlass-Light theme missing"
[ -x "$HOME/.local/bin/glass-appearance" ] && ok "glass-appearance installed ($("$HOME/.local/bin/glass-appearance" status))" || bad "glass-appearance missing"
case "$(gsettings get org.cinnamon panels-autohide)" in *intel*|*true*) bad "Cinnamon's own panel auto-hide is on again: it fights the dock (fix: gsettings set org.cinnamon panels-autohide \"['1:false', '2:false']\")" ;; *) ok "native panel auto-hide off (the dock hides itself)" ;; esac
echo "  alt+tab: $(gsettings get org.cinnamon alttab-switcher-style)"
pgrep -f "bin/glass-idle" >/dev/null && ok "glass-idle running (StandBy after 15 min, sleep after 60 min)" || bad "glass-idle not running: no StandBy clock and no screen lock when idle (start: ~/.local/bin/glass-idle &)"
[ -f "$HOME/.config/autostart/glass-idle.desktop" ] && ok "glass-idle starts with the session" || bad "glass-idle autostart missing"
grep -q "liquid-glass patch" "$HOME/.local/share/cinnamon/extensions/centered-cinnamon-dock@mostlynick3/6.4/extension.js" && ok "dock patch in place" || note "dock patch not present (dock updated?)"

echo; echo "== 3. Performance (desktop idle) =="
echo "  display: $(xrandr --current 2>/dev/null | grep '\*' | head -1 | sed 's/  */ /g')"
s=0; for i in $(seq 1 10); do s=$((s+$(cat /sys/class/drm/card1/device/gpu_busy_percent))); sleep 1; done
echo "  GPU idle load (10 s avg): $((s/10)) %   (baseline 0 %)"
echo "  VRAM in use: $(( $(cat /sys/class/drm/card1/device/mem_info_vram_used) / 1048576 )) MiB   (baseline 725 MiB)"
echo "  cinnamon CPU/RSS: $(ps -o %cpu=,rss= -p "$CPID" | awk '{printf "%s %% CPU, %d MiB", $1, $2/1024}')"
echo "  load average: $(cut -d' ' -f1-3 /proc/loadavg)"

echo; echo "== 4. Gaming =="
[ -x "$HOME/.local/bin/glass-profile" ] && ok "glass-profile installed" || bad "glass-profile missing"
"$HOME/.local/bin/glass-profile" status | sed 's/^/    /'
grep -q "glass-profile gaming" "$HOME/.config/gamemode.ini" 2>/dev/null && ok "GameMode hooks configured" || bad "GameMode hooks missing"
systemctl --user is-active gamemoded.service >/dev/null 2>&1 && ok "gamemoded active" || note "gamemoded not running now (starts on demand)"
[ -x /usr/games/steam ] && ok "Steam installed" || bad "Steam missing"
[ -f "$HOME/.steam/debian-installation/steamapps/appmanifest_211500.acf" ] && ok "RaceRoom in Linux Steam library ($(grep -E '"StateFlags"' "$HOME/.steam/debian-installation/steamapps/appmanifest_211500.acf" | tr -s '\t ' ' '))" || note "RaceRoom manifest not found"
ls -d "$HOME/.steam/debian-installation/steamapps/common/Proton"* 2>/dev/null | sed 's/^/    proton: /' || true
grep -q ' ro,' <(grep sdc3 /proc/mounts) && ok "Windows game drive still mounted read-only" || note "Windows game drive not mounted (or not read-only)"
dpkg -l mesa-vulkan-drivers:i386 2>/dev/null | grep -q '^ii' && ok "32-bit Vulkan driver present" || bad "32-bit Vulkan driver missing"

echo; echo "== 5. Apps and services =="
for b in "$HOME/.local/opt/localsend_app/localsend_app" "$HOME/.local/opt/nuclear/nuclear-music-player" "$HOME/.local/opt/opencode-desktop/OpenCode.AppImage" "$HOME/.opencode/bin/opencode"; do
  [ -x "$b" ] && ok "$(basename "$b") present" || bad "$b missing"
done
"$HOME/.opencode/bin/opencode" --version >/dev/null 2>&1 && ok "opencode CLI $("$HOME/.opencode/bin/opencode" --version 2>/dev/null)" || note "opencode CLI did not answer --version"
owner=$(busctl --user status org.freedesktop.Notifications 2>/dev/null | sed -n 's/^Comm=//p')
extra=$(pgrep -l -f "dunst|notify-osd|xfce4-notifyd|mako|swaync" | grep -v pgrep || true)
[ -z "$extra" ] && ok "one notification daemon: ${owner:-unknown}" || bad "extra notification daemon(s): $extra"

echo; echo "== 6. Safety net =="
for b in "$P"/backup/*/; do echo "    $(basename "$b")"; done
( cd "$P/backup/stage0-20261126-175933" && grep -v ' ./SHA256SUMS$' SHA256SUMS | sha256sum -c --quiet - >/dev/null 2>&1 ) && ok "Stage 0 backup checksums verify" || bad "Stage 0 backup checksum mismatch"
ls /timeshift/snapshots 2>/dev/null | sed 's/^/    timeshift: /' || note "Timeshift snapshot folder not readable without sudo (snapshots were verified when taken)"
echo "  home free space: $(df -h --output=avail "$HOME" | tail -1 | tr -d ' ')"

echo; echo "Report: $R"
echo "VERIFY DONE"
