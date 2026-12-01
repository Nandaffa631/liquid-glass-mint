#!/bin/bash
# Stage 40 test run: card click + Widgets app, then the real drag-and-drop test.
P="$HOME/liquid-glass-project"
bash "$P/scripts/test-localsend-card.sh"
sleep 1
bash "$P/scripts/test-localsend-drop.sh"
pgrep -af "bin/glass-localsend-drop" | head -2
