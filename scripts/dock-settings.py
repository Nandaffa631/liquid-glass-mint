#!/usr/bin/python3 -I
"""Create Centered Cinnamon Dock's settings file so only the bottom panel becomes a dock
(and the first-run dialog is skipped). Backs up any existing file. Run while the extension is disabled."""
import json, shutil, sys, time
from pathlib import Path

UUID = "centered-cinnamon-dock@mostlynick3"
SCHEMA = Path.home() / f".local/share/cinnamon/extensions/{UUID}/6.4/settings-schema.json"
DIR = Path.home() / f".config/cinnamon/spices/{UUID}"
F = DIR / f"{UUID}.json"

DOCK = {
    "enabled": True,
    "transparency": 45,          # only the small "dock is hidden here" bar
    "heightOffset": -6,          # float 6 px above the screen edge
    "autoHide": False,           # mutually exclusive with hideOnFullscreen
    "hoverPixels": 6,
    "noWindowShift": True,       # maximized windows use the full height; dock hides over them
    "animationTime": 250,        # snappier than the 500 ms default
    "showOnNoFocus": False,
    "zoomFactor": 1.25,          # hover magnification, restrained
    "zoomEnabled": True,
    "indicatorColor": "rgba(220, 220, 230, 1.0)",
    "showIndicator": True,
    "hideDelay": 800,
    "minWidth": 50,
    "hideOnFullscreen": True,    # hide when the focused window is maximized/fullscreen (like intellihide)
}

schema = json.loads(SCHEMA.read_text())
data = {}
for k, v in schema.items():
    e = dict(v)
    if "default" in e:
        e["value"] = e["default"]
    data[k] = e
data["schema-version"]["value"] = 2
data["panel-settings"]["value"] = {"welcomeShown": True, "monitor0_bottom": DOCK}

DIR.mkdir(parents=True, exist_ok=True)
if F.exists():
    bk = Path.home() / f"liquid-glass-project/backup/dock-settings-{time.strftime('%Y%m%d-%H%M%S')}.json"
    shutil.copy2(F, bk)
    print(f"previous dock settings backed up: {bk}")
tmp = F.with_suffix(".json.tmp")
tmp.write_text(json.dumps(data, indent=4))
tmp.replace(F)
print(f"wrote {F}")
print("monitor0_bottom:", json.dumps(DOCK))
