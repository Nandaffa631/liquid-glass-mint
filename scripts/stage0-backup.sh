#!/bin/bash
# Stage 0 backup: copies settings only. Deletes nothing, changes no settings, needs no sudo.
set -euo pipefail
B="$HOME/liquid-glass-project/backup/stage0-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$B"
echo "Backing up to $B"

# 1. Full dconf database (all Cinnamon/GTK/app settings) + Cinnamon-only subset
dconf dump / > "$B/dconf-full.ini"
dconf dump /org/cinnamon/ > "$B/dconf-org-cinnamon.ini"
cp -a "$HOME/.config/dconf/user" "$B/dconf-user.binary"

# 2. Extension/applet/desklet code and their settings
cp -a "$HOME/.local/share/cinnamon" "$B/local-share-cinnamon"
cp -a "$HOME/.config/cinnamon" "$B/config-cinnamon"

# 3. GTK config and theme/icon lists (themes themselves are not modified, so only listed)
cp -a "$HOME/.config/gtk-3.0" "$B/gtk-3.0"
[ -d "$HOME/.config/gtk-4.0" ] && cp -a "$HOME/.config/gtk-4.0" "$B/gtk-4.0"
[ -f "$HOME/.gtkrc-2.0" ] && cp -a "$HOME/.gtkrc-2.0" "$B/"
ls -la "$HOME/.themes" "$HOME/.icons" "$HOME/.local/share/icons" > "$B/theme-icon-dirs.txt" 2>&1
[ -d "$HOME/.config/autostart" ] && cp -a "$HOME/.config/autostart" "$B/autostart"
[ -f "$HOME/.config/gamemode.ini" ] && cp -a "$HOME/.config/gamemode.ini" "$B/"

# 4. Key settings in readable form
{
  for k in gtk-theme icon-theme cursor-theme font-name; do echo "interface.$k = $(gsettings get org.cinnamon.desktop.interface $k)"; done
  echo "cinnamon.theme = $(gsettings get org.cinnamon.theme name)"
  echo "wm.theme = $(gsettings get org.cinnamon.desktop.wm.preferences theme)"
  echo "wm.button-layout = $(gsettings get org.cinnamon.desktop.wm.preferences button-layout)"
  for k in enabled-extensions enabled-applets enabled-desklets panels-enabled panels-height panels-autohide desktop-effects-map desktop-effects-close desktop-effects-minimize window-effect-speed; do echo "cinnamon.$k = $(gsettings get org.cinnamon $k)"; done
  echo "muffin.unredirect-fullscreen-windows = $(gsettings get org.cinnamon.muffin unredirect-fullscreen-windows)"
  echo "background = $(gsettings get org.cinnamon.desktop.background picture-uri)"
} > "$B/settings-readable.txt"

# 5. Package/version inventory
dpkg-query -W -f='${Package}\t${Version}\n' > "$B/dpkg-packages.tsv"
flatpak list --columns=application,version,origin > "$B/flatpak.tsv" 2>&1 || true
cinnamon --version > "$B/versions.txt"; uname -r >> "$B/versions.txt"

# 6. Checksums so the backup can be verified later
( cd "$B" && find . -type f -print0 | xargs -0 sha256sum > SHA256SUMS )
du -sh "$B"
echo "DONE: $B"
