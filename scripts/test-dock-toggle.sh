#!/bin/bash
P="$HOME/liquid-glass-project"
gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "try { eval(imports.byteArray.toString(imports.gi.GLib.file_get_contents('$P/scripts/js/dock-toggle.js')[1])); } catch (e) { 'ERR ' + e }"
for i in $(seq 1 8); do echo "t+${i}s $(bash "$P/scripts/probe-dock-now.sh")"; sleep 1; done
