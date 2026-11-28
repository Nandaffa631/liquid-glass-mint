#!/bin/bash
# Read-only: who draws each open window's title bar. decorated=true -> Muffin draws it with the MacTahoe window
# theme (traffic lights); false -> the app draws its own (client-side), then the buttons depend on its toolkit.
P="$HOME/liquid-glass-project"
exec > >(tee "$P/reports/probe-titlebars.txt") 2>&1
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
ev "global.get_window_actors().map(a => a.meta_window).filter(w => w.get_window_type() == 0).map(w => w.get_wm_class() + ' | decorated=' + w.decorated + ' | gtk_app_id=' + (w.get_gtk_application_id() || '-') + ' | pid=' + w.get_pid()).join(' ;; ')" | sed 's/ ;; /\n/g'
for pid in $(gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "global.get_window_actors().map(a => a.meta_window).filter(w => w.get_window_type() == 0).map(w => w.get_pid()).join(' ')" | grep -o '[0-9][0-9 ]*[0-9]'); do
    exe=$(readlink /proc/$pid/exe 2>/dev/null)
    libs=$(grep -o -E "libgtk-4|libgtk-3|libadwaita|libQt[56]Core|libflutter|libcef|libelectron|libxul" /proc/$pid/maps 2>/dev/null | sort -u | tr '\n' ' ')
    echo "pid $pid $exe : $libs"
done
echo "gtk-4.0 user css: $(ls ~/.config/gtk-4.0 2>/dev/null | tr '\n' ' ')"
echo "gtk-3.0 theme: $(gsettings get org.cinnamon.desktop.interface gtk-theme), wm theme: $(gsettings get org.cinnamon.desktop.wm.preferences theme)"
echo DONE
