#!/bin/bash
# Read-only: is the LocalSend widget back under windows, and how much memory does it use?
gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "let w = global.get_window_actors().map(a => a.meta_window).find(x => x.get_title() === 'LocalSend drop'); w ? 'above=' + w.is_above() + ' type=' + w.get_window_type() + ' skip_taskbar=' + w.is_skip_taskbar() + ' on_all_workspaces=' + w.is_on_all_workspaces() + ' rect=' + (r => [r.x, r.y, r.width, r.height].join(','))(w.get_frame_rect()) : 'no widget'"
PID=$(pgrep -f "$HOME/.local/bin/glass-localsend-drop" | head -1)
echo "pid $PID RSS $(awk '/VmRSS/{print $2/1024 " MB"}' /proc/$PID/status) PSS $(awk '/^Pss:/{print $2/1024 " MB"}' /proc/$PID/smaps_rollup)"
