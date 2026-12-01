#!/bin/bash
# Stage 40 checks: reinstall + restart the helper, press the LocalSend card's button inside Cinnamon (no real click,
# so nothing else on screen is touched) and look for the file picker, then open the Widgets app for a screenshot.
P="$HOME/liquid-glass-project"; BIN="$HOME/.local/bin/glass-localsend-drop"
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
install -m 755 "$P/scripts/glass-localsend-drop" "$BIN"
install -m 644 "$P/apps/glass-widgets-editor/editor.html" "$HOME/.local/share/glass-widgets/editor.html"
pkill -f "$BIN" 2>/dev/null; sleep 0.5; setsid -f "$BIN" >/dev/null 2>&1 </dev/null; sleep 1
pgrep -af "$BIN" | head -1
# 1. click: emit 'clicked' on the card's button
ev "let d = (imports.ui.deskletManager.definitions || []).map(x => x.desklet).find(x => x && x.kind === 'localsend'); if (!d) 'no LocalSend card'; else { let b = d.box.get_first_child(); b.emit('clicked', 1); 'clicked ' + b.toString(); }"
for i in $(seq 1 30); do sleep 0.2; W=$(wmctrl -l | grep -F "Send with LocalSend" | awk '{print $1}' | head -1); [ -n "$W" ] && break; done
if [ -n "$W" ]; then
    echo "file picker opened: $W"; sleep 0.8
    gnome-screenshot -w -f "$P/screenshots/stage40-choose.png"
    wmctrl -i -c "$W"; sleep 0.5
    wmctrl -l | grep -qF "Send with LocalSend" && echo "picker still open" || echo "picker closed"
else
    echo "NO file picker window"
fi
pgrep -af "glass-localsend-drop --choose" | head -2
# 2. Widgets app
"$HOME/.local/bin/glass-widgets-editor" >/dev/null 2>&1 & ED=$!
for i in $(seq 1 30); do sleep 0.3; WID=$(wmctrl -l | awk '$NF=="Widgets"{print $1}' | head -1); [ -n "$WID" ] && break; done
sleep 3
wmctrl -i -a "$WID"; sleep 0.8
gnome-screenshot -w -f "$P/screenshots/stage40-editor.png"
wmctrl -i -c "$WID"; sleep 0.5; kill $ED 2>/dev/null
echo TEST-DONE
