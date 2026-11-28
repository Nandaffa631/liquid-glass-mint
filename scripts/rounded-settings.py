#!/usr/bin/python3 -I
"""Create Rounded Corners' settings file: round all windows at 12 px (matches WhiteSur's title bars).
Fullscreen windows are never rounded (built into the extension); maximized windows are skipped.
Backs up any existing file. Run while the extension is disabled."""
import json, shutil, time
from pathlib import Path

UUID = "RoundedCorners@klangman"
SCHEMA = Path.home() / f".local/share/cinnamon/extensions/{UUID}/6.0/settings-schema.json"
DIR = Path.home() / f".config/cinnamon/spices/{UUID}"
F = DIR / f"{UUID}.json"

VALUES = {
    "auto-include": True,        # round every normal window (exclusions possible later)
    "corner-radius": 12,         # = WhiteSur-Dark window radius
    "corners-top": True,
    "corners-bottom": True,
    "disable-maximized": True,   # maximized windows stay square, like macOS/iPadOS
    "border-mode": "match",      # rebuild each window's own border at the clipped corners
    "shadow-enabled": True,
    "shadow-size": 20,
    "shadow-offset": 3,
    "shadow-opacity": 40,        # focused window
    "shadow-unfocused-opacity": 22,
    "shadow-color-mode": "black",
}

schema = json.loads(SCHEMA.read_text())
data = {}
for k, v in schema.items():
    e = dict(v)
    if "default" in e:
        e["value"] = e["default"]
    data[k] = e
for k, v in VALUES.items():
    if k not in data:
        raise SystemExit(f"ABORT: {k} not in schema")
    data[k]["value"] = v
data["new-install"]["value"] = 0   # skip the first-run notice

DIR.mkdir(parents=True, exist_ok=True)
if F.exists():
    bk = Path.home() / f"liquid-glass-project/backup/rounded-settings-{time.strftime('%Y%m%d-%H%M%S')}.json"
    shutil.copy2(F, bk); print(f"previous settings backed up: {bk}")
tmp = F.with_suffix(".json.tmp"); tmp.write_text(json.dumps(data, indent=4)); tmp.replace(F)
print(f"wrote {F}")
for k, v in VALUES.items(): print(f"  {k} = {v!r}")
