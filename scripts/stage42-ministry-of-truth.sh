#!/bin/bash
# Stage 42: install Ministry of Truth, the on-demand local assistant (model: minitrue).
# Nothing here starts at login: the widget and the Super+G shortcut start the bar only when used.
set -e

ROOT="$HOME/liquid-glass-project"
BIN="$HOME/.local/bin"
APPS="$HOME/.local/share/applications"
DATA="$HOME/.local/share/glass-widgets"
DESKLET="$HOME/.local/share/cinnamon/desklets/glass-widgets@liquid-glass"
EYE="$HOME/.local/share/cinnamon/extensions/big-brother-eye@liquid-glass"

install -d "$BIN" "$APPS" "$DATA" "$DESKLET" "$EYE"

install -m 755 "$ROOT/apps/ministry-of-truth/ministry-of-truth" "$BIN/ministry-of-truth"
install -m 755 "$ROOT/apps/glass-widgets-editor/glass-widgets-editor" "$BIN/glass-widgets-editor"
install -m 644 "$ROOT/apps/ministry-of-truth/org.liquidglass.MinistryOfTruth.desktop" \
    "$APPS/org.liquidglass.MinistryOfTruth.desktop"
install -m 644 "$ROOT/apps/glass-widgets-editor/editor.html" "$DATA/editor.html"

install -m 644 "$ROOT/desklets/glass-widgets@liquid-glass/desklet.js" "$DESKLET/desklet.js"
install -m 644 "$ROOT/desklets/glass-widgets@liquid-glass/settings-schema.json" "$DESKLET/settings-schema.json"
install -m 644 "$ROOT/desklets/glass-widgets@liquid-glass/metadata.json" "$DESKLET/metadata.json"

# The menu eye gets the sketch's game-detected (bored) face too.
install -m 644 "$ROOT/extensions/big-brother-eye@liquid-glass/extension.js" "$EYE/extension.js"
install -m 644 "$ROOT/extensions/big-brother-eye@liquid-glass/metadata.json" "$EYE/metadata.json"

# Remove the first draft's names (Glass AI).
rm -f "$BIN/glass-ai" "$APPS/org.liquidglass.GlassAI.desktop"

update-desktop-database "$APPS" >/dev/null 2>&1 || true

# Move the old config over and point it at the minitrue model.
python3 - <<'PY'
import json
import os
import shutil

home = os.path.expanduser('~')
old = os.path.join(home, '.config', 'glass-ai', 'config.json')
new_dir = os.path.join(home, '.config', 'ministry-of-truth')
new = os.path.join(new_dir, 'config.json')

if os.path.exists(old) and not os.path.exists(new):
    cfg = json.load(open(old))
    cfg['model'] = 'minitrue'
    os.makedirs(new_dir, exist_ok=True)
    with open(new, 'w') as f:
        json.dump(cfg, f, indent=2)
        f.write('\n')
    shutil.rmtree(os.path.dirname(old), ignore_errors=True)
    print('migrated config ->', new)
elif os.path.exists(new):
    cfg = json.load(open(new))
    if cfg.get('model') == 'qwen3.5:4b':
        cfg['model'] = 'minitrue'
        with open(new, 'w') as f:
            json.dump(cfg, f, indent=2)
            f.write('\n')
        print('config model -> minitrue')
PY

# minitrue is an Ollama alias of qwen3.5:4b: the blobs are shared, no extra 3 GB on disk.
if command -v ollama >/dev/null 2>&1; then
    if ! ollama list 2>/dev/null | awk 'NR > 1 {print $1}' | grep -qE '^minitrue(:latest)?$'; then
        tmp="$(mktemp)"
        printf 'FROM qwen3.5:4b\n' > "$tmp"
        ollama create minitrue -f "$tmp" >/dev/null
        rm -f "$tmp"
        echo "created Ollama model minitrue (alias of qwen3.5:4b)"
    else
        echo "Ollama model minitrue already present"
    fi
fi

# Optional keyboard shortcut: Super+G opens the bar. Existing custom shortcuts are preserved.
python3 - <<'PY'
import ast
import subprocess

SCHEMA = 'org.cinnamon.desktop.keybindings'
BASE = '/org/cinnamon/desktop/keybindings/custom-keybindings/'
CMD = '/home/nandaffa/.local/bin/ministry-of-truth --bar'
OLD_CMDS = ('/home/nandaffa/.local/bin/glass-ai --bar',)


def get(schema, key):
    return subprocess.check_output(['gsettings', 'get', schema, key]).decode().strip()


def set_(schema, key, value):
    subprocess.check_call(['gsettings', 'set', schema, key, value])


def path_of(name):
    return 'org.cinnamon.desktop.keybindings.custom-keybinding:' + BASE + name + '/'


raw = get(SCHEMA, 'custom-list')
try:
    current = ast.literal_eval(raw.replace('@as ', ''))
except Exception:
    current = []

target = None
for name in current:
    try:
        cmd = get(path_of(name), 'command').strip("'")
        label = get(path_of(name), 'name').strip("'")
    except Exception:
        continue
    if cmd == CMD or cmd in OLD_CMDS or label == 'Glass AI':
        target = name
        break

if target is None:
    used = set(current)
    n = 0
    while 'custom%d' % n in used:
        n += 1
    target = 'custom%d' % n
    current.append(target)
    set_(SCHEMA, 'custom-list', str(current).replace('"', "'"))

set_(path_of(target), 'name', "'Ministry of Truth'")
set_(path_of(target), 'command', "'%s'" % CMD)
set_(path_of(target), 'binding', "['<Super>g']")
print('shortcut Super+G -> %s (%s)' % (CMD, target))
PY

bash "$ROOT/scripts/restart-cinnamon.sh" >/dev/null 2>&1 || true

echo "Ministry of Truth installed:"
echo "  $BIN/ministry-of-truth --bar      (also Super+G)"
echo "  $BIN/ministry-of-truth --full     (full conversation window)"
echo "  $BIN/ministry-of-truth --unload   (free minitrue from RAM)"
echo "Add the widget from the Glass Widgets editor: + Ministry of Truth"
