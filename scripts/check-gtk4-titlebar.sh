#!/bin/bash
# Do GTK4/libadwaita apps already get MacTahoe title buttons? Opens System Monitor (GTK4), screenshots its title bar,
# closes it. Read-only apart from opening that window.
P="$HOME/liquid-glass-project"
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
FIND="let w = global.get_window_actors().map(a => a.meta_window).find(x => (x.get_wm_class() || '').toLowerCase().includes('system-monitor'));"
grep -o -E "libadwaita[^ ]*|libgtk-4[^ ]*" <(ldd /usr/bin/gnome-system-monitor) | sort -u
dpkg -s libadwaita-1-0 2>/dev/null | grep -E "^Version|^Maintainer"
gnome-system-monitor >/dev/null 2>&1 &
for i in $(seq 1 50); do r=$(ev "$FIND !!w"); [[ "$r" == *true* ]] && break; sleep 0.1; done
sleep 1.5
ev "$FIND w.move_resize_frame(true, 300, 140, 760, 460); w.activate(global.get_current_time()); 'decorated=' + w.decorated"
sleep 1.2
gnome-screenshot -f "$P/screenshots/gtk4-titlebar.png"
python3 -I -c "from PIL import Image; im = Image.open('$P/screenshots/gtk4-titlebar.png').convert('RGB'); c = im.crop((290, 130, 1070, 200)); c.resize((c.width * 2, c.height * 2)).save('$P/screenshots/gtk4-titlebar-crop.png')"
ev "global.get_window_actors().map(a => a.meta_window).filter(x => (x.get_wm_class() || '').toLowerCase().includes('system-monitor')).forEach(x => x.delete(global.get_current_time())); 'closed'"
echo DONE
