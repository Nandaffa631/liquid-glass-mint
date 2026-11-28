#!/bin/bash
# Install glass-profile and check that neither Blur Cinnamon nor Rounded Corners is left "new-install"
# after a gaming -> daily cycle (that flag makes them show a welcome notification).
set -u
P="$HOME/liquid-glass-project"
install -m 755 "$P/scripts/glass-profile" "$HOME/.local/bin/glass-profile"
flags() { for u in BlurCinnamon@klangman RoundedCorners@klangman; do
  printf '%s=%s ' "$u" "$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["new-install"]["value"])' "$HOME/.config/cinnamon/spices/$u/$u.json")"; done; echo; }
"$HOME/.local/bin/glass-profile" gaming; sleep 5; echo "while gaming: $(flags)"
"$HOME/.local/bin/glass-profile" daily;  sleep 8; echo "after daily : $(flags)"
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
gnome-screenshot -f "$P/screenshots/profile-flags-after.png" 2>/dev/null || true
echo "FLAGS DONE"
