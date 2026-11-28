#!/bin/bash
# Stage 21: final checks.
#  1. read-only health check (phase6-verify.sh)
#  2. apps launch: start LocalSend, Nuclear, OpenCode Desktop, check each opens a window, close only what we started
#  3. rollback test: switch the look back to the original Stage 0 appearance, screenshot, then restore the
#     Liquid Glass appearance and check every value came back exactly
set -u
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"; S="$P/screenshots"

echo "######## 1. verify"
bash "$P/scripts/phase6-verify.sh" | grep -E "\[(OK|FAIL|NOTE)\]|display:|GPU idle|VRAM|cinnamon CPU|alt\+tab|Report:"

echo; echo "######## 2. apps launch"
launch() {   # $1 name, $2 window-title regex, rest = command
    local name="$1" rx="$2"; shift 2
    setsid "$@" >/dev/null 2>&1 & local pid=$!
    local found=""
    for _ in $(seq 1 30); do
        sleep 1
        found=$(wmctrl -l 2>/dev/null | grep -iE "$rx" | head -1)
        [ -n "$found" ] && break
    done
    if [ -n "$found" ]; then echo "  [OK]   $name opened a window: $(echo "$found" | cut -c 15-80)"
    else echo "  [FAIL] $name: no window within 30 s"; fi
    gnome-screenshot -f "$S/stage21-app-$name.png" 2>/dev/null
    kill -TERM -- -"$pid" 2>/dev/null; sleep 2; kill -KILL -- -"$pid" 2>/dev/null
}
command -v wmctrl >/dev/null || echo "  [NOTE] wmctrl missing; window detection will fail"
pgrep -f localsend_app >/dev/null && echo "  [NOTE] LocalSend already running, skipped" || launch localsend "localsend" "$HOME/.local/opt/localsend_app/localsend_app"
pgrep -f nuclear-music-player >/dev/null && echo "  [NOTE] Nuclear already running, skipped" || launch nuclear "nuclear" "$HOME/.local/opt/nuclear/nuclear-music-player"
pgrep -f OpenCode.AppImage >/dev/null && echo "  [NOTE] OpenCode already running, skipped" || launch opencode "opencode" "$HOME/.local/opt/opencode-desktop/OpenCode.AppImage"

echo; echo "######## 3. rollback test (appearance)"
KEYS="org.cinnamon.desktop.interface gtk-theme
org.cinnamon.desktop.interface icon-theme
org.cinnamon.desktop.interface cursor-theme
org.cinnamon.desktop.wm.preferences theme
org.cinnamon.desktop.wm.preferences button-layout
org.cinnamon.theme name"
SAVE="$P/backup/stage21-appearance-$(date +%Y%m%d-%H%M%S).txt"
while read -r schema key; do echo "$schema $key $(gsettings get "$schema" "$key")"; done <<< "$KEYS" > "$SAVE"
echo "  saved current look: $SAVE"
# original values from backup/stage0-20261126-175933/settings-readable.txt
gsettings set org.cinnamon.desktop.interface gtk-theme 'WhiteSur-Dark'
gsettings set org.cinnamon.desktop.interface icon-theme 'Pebble-Slate'
gsettings set org.cinnamon.desktop.interface cursor-theme 'Yaru'
gsettings set org.cinnamon.desktop.wm.preferences theme 'Mint-Y'
gsettings set org.cinnamon.desktop.wm.preferences button-layout ':minimize,maximize,close'
gsettings set org.cinnamon.theme name 'Mint-Y-Dark-Aqua'
sleep 5; gnome-screenshot -f "$S/stage21-rollback-original.png" 2>/dev/null
echo "  original look applied (screenshot stage21-rollback-original.png); restoring..."
while read -r schema key val; do gsettings set "$schema" "$key" "$val"; done < "$SAVE"
sleep 5; gnome-screenshot -f "$S/stage21-rollback-restored.png" 2>/dev/null
diff <(while read -r schema key; do echo "$schema $key $(gsettings get "$schema" "$key")"; done <<< "$KEYS") "$SAVE" >/dev/null \
    && echo "  [OK]   every appearance value restored exactly" || echo "  [FAIL] restored values differ from the saved ones"
pgrep -x cinnamon >/dev/null && echo "  [OK]   cinnamon still running" || echo "  [FAIL] cinnamon not running"
echo "STAGE21 DONE"
