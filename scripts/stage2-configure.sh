#!/bin/bash
# Stage 2b: apply the Daily Liquid Glass profile. User-level, no sudo.
set -euo pipefail
S="$HOME/liquid-glass-project/scripts"
EXTS="$(gsettings get org.cinnamon enabled-extensions)"
echo "== Pause Blur Cinnamon while its settings file is edited =="
gsettings set org.cinnamon enabled-extensions "[]"
sleep 2
python3 -I "$S/blur-daily-profile.py"
echo "== Re-enable =="
gsettings set org.cinnamon enabled-extensions "$EXTS"
sleep 4
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
echo "extensions: $(gsettings get org.cinnamon enabled-extensions)"
grep -E 'BlurCinnamon|JS ERROR' "$HOME/.xsession-errors" | tail -6
echo "STAGE 2b DONE"
