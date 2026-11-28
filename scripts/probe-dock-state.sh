#!/bin/bash
P="$HOME/liquid-glass-project"
gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "try { eval(imports.byteArray.toString(imports.gi.GLib.file_get_contents('$P/scripts/js/dock-state.js')[1])); } catch (e) { 'ERR ' + e }" | sed 's/ || /\n/g' | tee "$P/reports/probe-dock-state.txt"
