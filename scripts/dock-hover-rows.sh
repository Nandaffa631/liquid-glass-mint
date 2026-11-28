#!/bin/bash
# Show the frames of one phase of the last test-dock-hover.sh run. Usage: dock-hover-rows.sh hold
P="$HOME/liquid-glass-project"
JS=$(sed "s/PHASE/'${1:-hold}'/" "$P/scripts/js/dock-hover-rows.js")
gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$JS" | sed 's/ || /\n/g'
