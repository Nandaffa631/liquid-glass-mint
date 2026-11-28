#!/bin/bash
# Stage 34:
#   1. MacTahoe for GTK4/libadwaita apps (traffic-light title buttons). Uses the GTK4 CSS that the reviewed MacTahoe
#      install of Stage 12 already built in ~/.themes/MacTahoe-{Dark,Light}/gtk-4.0 (no installer run: its -l option
#      would also install the gnome-theme-switcher app). Copies both variants to ~/.config/gtk-4.0 and writes a
#      gtk.css that imports the current one; glass-appearance switches it with light/dark.
#   2. Dock: waits 5.5 s (was 0.8 s) before it sinks again over a maximized window.
# Rollback: bash scripts/stage34-gtk4-dock-delay.sh --rollback <backup dir>
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"
G4="$HOME/.config/gtk-4.0"
DS="$HOME/.config/cinnamon/spices/centered-cinnamon-dock@mostlynick3/centered-cinnamon-dock@mostlynick3.json"
UUID="centered-cinnamon-dock@mostlynick3"
edit_list() {
python3 -I - "$1" "$2" "$(gsettings get org.cinnamon enabled-extensions)" <<'EOF'
import ast, sys
op, uuid, cur = sys.argv[1], sys.argv[2], sys.argv[3]
lst = [] if cur.strip() in ("@as []", "[]") else ast.literal_eval(cur)
if op == "add" and uuid not in lst: lst.append(uuid)
if op == "remove": lst = [x for x in lst if x != uuid]
print(str(lst))
EOF
}
restart_dock() {   # Stage 35b: no hot restart of the dock any more (list toggles reused a dead cached module;
                   # reloads stacked leftovers and froze Cinnamon). Settings apply at the next Cinnamon restart.
    echo "  dock settings saved: restart Cinnamon once (Ctrl+Alt+Esc) to apply them"
}

if [ "${1:-}" = "--rollback" ]; then
    BK="${2:?give the backup dir}"
    if [ -f "$BK/gtk-4.0-did-not-exist" ]; then rm -rf "$G4"; else rm -rf "$G4"; cp -a "$BK/gtk-4.0" "$G4"; fi
    cp -p "$BK/glass-appearance" "$HOME/.local/bin/glass-appearance"
    cp -p "$BK/dock-settings.json" "$DS"; restart_dock
    echo "Stage 34 rolled back (restart GTK4 apps to see it)"; exit 0
fi

BK="$P/backup/stage34-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK"
if [ -e "$G4" ]; then cp -a "$G4" "$BK/gtk-4.0"; else touch "$BK/gtk-4.0-did-not-exist"; fi
cp -p "$HOME/.local/bin/glass-appearance" "$BK/glass-appearance"
cp -p "$DS" "$BK/dock-settings.json"
echo "backup: $BK"

echo "== GTK4"
mkdir -p "$G4"
for m in Dark Light; do
    src="$HOME/.themes/MacTahoe-$m/gtk-4.0"
    [ -f "$src/gtk.css" ] || { echo "ABORT: missing $src"; exit 1; }
    rm -rf "$G4/MacTahoe-$m"; cp -a "$src" "$G4/MacTahoe-$m"
done
install -m 755 "$P/scripts/glass-appearance" "$HOME/.local/bin/glass-appearance"
case "$(gsettings get org.cinnamon.theme name)" in *Light*) M=Light ;; *) M=Dark ;; esac
printf '/* glass-appearance (liquid-glass-project): MacTahoe for GTK4/libadwaita apps */\n@import url("MacTahoe-%s/gtk.css");\n' "$M" > "$G4/gtk.css"
echo "  ~/.config/gtk-4.0/gtk.css -> MacTahoe-$M"

echo "== dock hide delay"
python3 -I - "$DS" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
b = d["panel-settings"]["value"]["monitor0_bottom"]
print(f"  hideDelay: {b['hideDelay']} -> 5500"); b["hideDelay"] = 5500
json.dump(d, open(p, "w"), indent=4)
EOF
restart_dock
echo STAGE34-OK
