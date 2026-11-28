#!/bin/bash
# Move the staged RaceRoom copy into the Linux Steam library (same filesystem: instant, no extra space).
# Steam must be closed, or it may rewrite the manifest while we move it.
set -euo pipefail
STAGE="$HOME/SteamStaging/steamapps"
LIB="$HOME/.steam/debian-installation/steamapps"
if pgrep -x steam >/dev/null || pgrep -f steamwebhelper >/dev/null; then
  echo "ABORT: Steam is still running. Use Steam -> Exit, wait 10 s, run again."; exit 1; fi
[ -e "$LIB/common/raceroom racing experience" ] && { echo "ABORT: RaceRoom already exists in the library"; exit 1; }
mkdir -p "$LIB/common"
mv "$STAGE/common/raceroom racing experience" "$LIB/common/"
mv "$STAGE/appmanifest_211500.acf" "$LIB/"
echo "== now in the Steam library =="
ls -la "$LIB"
printf '%s files, %s\n' "$(find "$LIB/common/raceroom racing experience" -type f | wc -l)" \
  "$(du -s --apparent-size -B1M "$LIB/common/raceroom racing experience" | cut -f1) MiB"
rmdir "$STAGE/common" "$STAGE" "$HOME/SteamStaging" 2>/dev/null || true
echo "MOVE DONE"
