#!/bin/bash
# Copy RaceRoom from the READ-ONLY Windows drive to a staging folder on the NVMe.
# Source is never modified (it is mounted ro). Destination can be deleted at any time.
set -euo pipefail
SRC="/media/$USER/Main place for games and data/SteamLibrary/steamapps"
DST="$HOME/SteamStaging/steamapps"
mkdir -p "$DST/common"
grep -q ' ro,' <(grep sdc3 /proc/mounts) || { echo "ABORT: game drive is not mounted read-only"; exit 1; }
echo "Copying 71 GB, roughly 8-15 minutes from the HDD..."
rsync -rt --info=progress2 --human-readable "$SRC/common/raceroom racing experience" "$DST/common/"
cp "$SRC/appmanifest_211500.acf" "$DST/"
echo "== verify: file count and size =="
for d in "$SRC/common/raceroom racing experience" "$DST/common/raceroom racing experience"; do
  printf '%s files, %s  %s\n' "$(find "$d" -type f | wc -l)" "$(du -s --apparent-size -B1M "$d" | cut -f1) MiB" "$d"; done
echo "COPY DONE"
