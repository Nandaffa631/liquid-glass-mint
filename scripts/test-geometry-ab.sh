#!/bin/bash
# A/B: is the size after maximize -> unmaximize the same with and without glass-motion? (test calculator only)
P="$HOME/liquid-glass-project"
exec > >(tee "$P/reports/test-geometry-ab.txt") 2>&1
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
FIND="let w = global.get_window_actors().map(a => a.meta_window).find(x => (x.get_wm_class() || '').toLowerCase().includes('calculator'));"
RECT="let r = w.get_frame_rect(); [r.x, r.y, r.width, r.height].join(',')"
round() {
    gnome-calculator >/dev/null 2>&1 &
    for i in $(seq 1 40); do r=$(ev "$FIND !!w"); [[ "$r" == *true* ]] && break; sleep 0.1; done
    sleep 1
    ev "$FIND w.move_resize_frame(true, 400, 130, 560, 560); 0" >/dev/null; sleep 1.2
    echo "$1 before:  $(ev "$FIND $RECT")"
    ev "$FIND w.maximize(imports.gi.Meta.MaximizeFlags.BOTH); 0" >/dev/null; sleep 1
    echo "$1 max:     $(ev "$FIND $RECT")"
    ev "$FIND w.unmaximize(imports.gi.Meta.MaximizeFlags.BOTH); 0" >/dev/null; sleep 1.2
    echo "$1 after:   $(ev "$FIND $RECT")"
    ev "global.get_window_actors().map(a => a.meta_window).filter(x => (x.get_wm_class() || '').toLowerCase().includes('calculator')).forEach(x => x.delete(global.get_current_time())); 0" >/dev/null
    sleep 1
}
EXTS=$(gsettings get org.cinnamon enabled-extensions)
round "with glass-motion   "
gsettings set org.cinnamon enabled-extensions "$(echo "$EXTS" | sed "s/, 'glass-motion@liquid-glass'//")"; sleep 1.5
echo "blocked now: $(ev "JSON.stringify(Main.wm.__lgMotionBlocked)")"
round "Cinnamon's own      "
gsettings set org.cinnamon enabled-extensions "$EXTS"; sleep 1.5
echo "blocked again: $(ev "JSON.stringify(Main.wm.__lgMotionBlocked)")"
echo DONE
