#!/bin/bash
# Real drag-and-drop test: a test window offers a file, a virtual pointer drags it onto the LocalSend card
# (Glass Widgets desklet) while a maximized calculator covers it.
# Then screenshots the widget (its "Sent" message) and the LocalSend window (the file count).
P="$HOME/liquid-glass-project"
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
F="$P/reports/localsend-drop-test.txt"; echo "dropped on the widget $(date)" > "$F"
# a maximized test calculator covers the widget (so a failed raise drops on the calculator, nothing else)
FIND="let w = global.get_window_actors().map(a => a.meta_window).find(x => (x.get_wm_class() || '').toLowerCase().includes('calculator'));"
gnome-calculator >/dev/null 2>&1 &
for i in $(seq 1 40); do r=$(ev "$FIND !!w"); [[ "$r" == *true* ]] && break; sleep 0.1; done
sleep 1
ev "$FIND w.maximize(imports.gi.Meta.MaximizeFlags.BOTH); w.activate(global.get_current_time()); 'calculator covers the widget'"
sleep 1
python3 "$P/scripts/test-drag-source.py" "$F" &
SRC=$!
sleep 2
ev "eval(imports.byteArray.toString(imports.gi.GLib.file_get_contents('$P/scripts/js/drag-to-widget.js')[1]))"
sleep 1.6
ev "let w = global.get_window_actors().map(a => a.meta_window).find(x => x.get_title() === 'LocalSend drop'); 'drop target during drag: ' + (w ? 'shown, above=' + w.is_above() + ' at ' + [w.get_frame_rect().x, w.get_frame_rect().y, w.get_frame_rect().width, w.get_frame_rect().height] : 'none')"
sleep 0.6
gnome-screenshot -f "$P/screenshots/localsend-drop-widget.png"
sleep 2
ev "global.get_window_actors().map(a => a.meta_window).filter(w => /localsend_app/i.test(w.get_wm_class() || '')).map(w => { w.activate(global.get_current_time()); return w.get_title(); }).join(',')"
sleep 1
gnome-screenshot -w -f "$P/screenshots/localsend-after-drop.png"
kill $SRC 2>/dev/null
ev "global.get_window_actors().map(a => a.meta_window).filter(x => (x.get_wm_class() || '').toLowerCase().includes('calculator')).forEach(x => x.delete(global.get_current_time())); 'calculator closed'"
sleep 2
ev "'drop target after the drop: ' + (global.get_window_actors().some(a => a.meta_window.get_title() === 'LocalSend drop') ? 'still shown' : 'gone')"
python3 -I -c "
from PIL import Image
im = Image.open('$P/screenshots/localsend-drop-widget.png').convert('RGB'); w, h = im.size
im.crop((0, h - 200, 420, h - 40)).resize((840, 320)).save('$P/screenshots/localsend-drop-widget-crop.png')
im2 = Image.open('$P/screenshots/localsend-after-drop.png').convert('RGB'); im2.resize((im2.width * 2 // 3, im2.height * 2 // 3)).save('$P/screenshots/localsend-after-drop-small.png'); print('saved')"
echo DONE
