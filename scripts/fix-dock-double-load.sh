#!/bin/bash
# Stage 32b: the centered dock extension was loaded twice within 5 ms during the Stage 32 install (a ReloadXlet plus
# the enabled-extensions change), the second enable() ran on top of the first and both panels fell back to
# Cinnamon's plain full-width bars. Fix: one clean disable -> enable of that extension. No settings are changed.
set -euo pipefail
UUID="centered-cinnamon-dock@mostlynick3"
FULL=$(gsettings get org.cinnamon enabled-extensions)
WITHOUT=$(python3 -I -c "import ast,sys; l=ast.literal_eval(sys.argv[1]); print(str([x for x in l if x != sys.argv[2]]))" "$FULL" "$UUID")
echo "before: $FULL"
gsettings set org.cinnamon enabled-extensions "$WITHOUT"
sleep 2
gsettings set org.cinnamon enabled-extensions "$FULL"
sleep 3
echo "after:  $(gsettings get org.cinnamon enabled-extensions)"
grep -n -E "centered-cinnamon-dock|JS ERROR" ~/.xsession-errors | tail -4
echo FIX-DONE
