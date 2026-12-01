#!/bin/bash
# Stage 40: LocalSend becomes a Glass Widgets card (kind "localsend"): same glass as the other widgets, added and
# moved in the Widgets app. glass-localsend-drop now only puts a drop target over the card while a drag is going on.
# Rollback: bash scripts/stage40-localsend-glass-widget.sh --rollback   (removes the LocalSend cards and the helper)
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "ABORT: do not run as root"; exit 1; }
P="$HOME/liquid-glass-project"; A="$P/apps/glass-widgets-editor"; UUID="glass-widgets@liquid-glass"
SPICES="$HOME/.config/cinnamon/spices/$UUID"
BIN="$HOME/.local/bin/glass-localsend-drop"
AUTO="$HOME/.config/autostart/glass-localsend-drop.desktop"
BK="$P/backup/stage40-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"
gsettings get org.cinnamon enabled-desklets > "$BK/enabled-desklets.txt"
cp -a "$SPICES" "$BK/spices" 2>/dev/null || true

if [ "${1:-}" = "--rollback" ]; then
    python3 -I - "$SPICES" <<'PY'
import ast, json, os, subprocess, sys
spices = sys.argv[1]
cur = ast.literal_eval(subprocess.check_output(["gsettings", "get", "org.cinnamon", "enabled-desklets"], text=True))
keep = []
for e in cur:
    p = e.split(":")
    try:
        kind = json.load(open(os.path.join(spices, p[1] + ".json")))["kind"]["value"] if p[0] == "glass-widgets@liquid-glass" else None
    except Exception:
        kind = None
    if kind != "localsend":
        keep.append(e)
subprocess.check_call(["gsettings", "set", "org.cinnamon", "enabled-desklets", str(keep)])
print("LocalSend cards removed:", len(cur) - len(keep))
PY
    pkill -f "$BIN" 2>/dev/null || true
    rm -f "$AUTO" "$BIN" "$HOME/.cache/glass-widgets/localsend.json"
    echo "rolled back (backup: $BK)"; exit 0
fi

# 1. desklet, editor app, helper
rm -rf "$HOME/.local/share/cinnamon/desklets/$UUID"; cp -r "$P/desklets/$UUID" "$HOME/.local/share/cinnamon/desklets/"
install -m 755 "$A/glass-widgets-editor" "$HOME/.local/bin/glass-widgets-editor"
install -m 644 "$A/editor.html" "$HOME/.local/share/glass-widgets/editor.html"
install -m 755 "$P/scripts/glass-localsend-drop" "$BIN"
mkdir -p "$(dirname "$AUTO")"
cat > "$AUTO" <<DESKTOP
[Desktop Entry]
Type=Application
Name=LocalSend drop helper
Comment=Lets files be dropped on the LocalSend card of Glass Widgets (liquid-glass-project)
Exec=$BIN
X-GNOME-Autostart-enabled=true
X-GNOME-Autostart-Delay=4
NoDisplay=true
DESKTOP
rm -f "$HOME/.config/glass-widgets/localsend.json"      # position of the old Stage 39 window, no longer used

# 2. one LocalSend card at the bottom left (where the old window was), unless there is one already
python3 -I - "$SPICES" "$HOME/.local/share/cinnamon/desklets/$UUID/settings-schema.json" <<'PY'
import ast, json, os, subprocess, sys
spices, schema_path = sys.argv[1], sys.argv[2]
UUID = "glass-widgets@liquid-glass"
g = lambda k: subprocess.check_output(["gsettings", "get", "org.cinnamon", k], text=True).strip()
cur = ast.literal_eval(g("enabled-desklets"))
def kind(i):
    try: return json.load(open(os.path.join(spices, i + ".json")))["kind"]["value"]
    except Exception: return None
if any(e.startswith(UUID + ":") and kind(e.split(":")[1]) == "localsend" for e in cur):
    print("LocalSend card already there"); sys.exit(0)
used = [int(e.split(":")[1]) for e in cur if e.split(":")[1].isdigit()]
inst = max([int(g("next-desklet-id").split()[-1])] + [u + 1 for u in used])
conf = json.load(open(schema_path))
for v in conf.values():
    v["value"] = v.get("default")
conf["kind"]["value"] = "localsend"
os.makedirs(spices, exist_ok=True)
json.dump(conf, open(os.path.join(spices, f"{inst}.json"), "w"), indent=4)
subprocess.check_call(["gsettings", "set", "org.cinnamon", "next-desklet-id", str(inst + 1)])
subprocess.check_call(["gsettings", "set", "org.cinnamon", "enabled-desklets", str(cur + [f"{UUID}:{inst}:16:632"])])
print("LocalSend card added as desklet", inst)
PY

# 3. restart the helper, then Cinnamon once (desklet code is only read at load)
pkill -f "$BIN" 2>/dev/null || true
sleep 0.5
setsid -f "$BIN" >/dev/null 2>&1 </dev/null
bash "$P/scripts/restart-cinnamon.sh"
sleep 3
pgrep -af "$BIN" | head -1
cat "$HOME/.cache/glass-widgets/localsend.json" 2>/dev/null; echo
echo "backup: $BK"
echo STAGE40-OK
