#!/bin/bash
# Does LocalSend accept files as command-line arguments? Opens it with a small test file and screenshots its window.
# Usage: test-localsend-args.sh <tag> [extra args before the file]
P="$HOME/liquid-glass-project"; TAG="${1:-a}"; shift || true
LS="$HOME/.local/opt/localsend_app/localsend_app"
F="$P/reports/localsend-test.txt"
echo "LocalSend drop test $(date)" > "$F"; [ -n "${SECOND:-}" ] && { F="$P/reports/localsend-test-2.txt"; echo "second file, bigger: $(seq 1 200)" > "$F"; }
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
echo "running before: $(pgrep -f localsend_app | wc -l)"
"$LS" "$@" "$F" >/dev/null 2>&1 &
sleep 5
ev "global.get_window_actors().map(a => a.meta_window).filter(w => /localsend/i.test(w.get_wm_class() || '')).map(w => { let r = w.get_frame_rect(); w.activate(global.get_current_time()); return w.get_wm_class() + ' \"' + w.get_title() + '\" ' + [r.x, r.y, r.width, r.height].join(','); }).join(' ; ')"
sleep 1
gnome-screenshot -w -f "$P/screenshots/localsend-$TAG.png" 2>/dev/null || gnome-screenshot -f "$P/screenshots/localsend-$TAG.png"
echo "running after: $(pgrep -f localsend_app | wc -l)"
echo DONE
