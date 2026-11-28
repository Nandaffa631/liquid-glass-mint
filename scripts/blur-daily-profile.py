#!/usr/bin/python3 -I
"""Apply the 'Daily' Liquid Glass profile to Blur Cinnamon's settings file.
Backs up the current file first. Only changes the keys listed below.
Run while the extension is disabled; the wrapper shell script handles that."""
import json, shutil, sys, time
from pathlib import Path

F = Path.home() / ".config/cinnamon/spices/BlurCinnamon@klangman/BlurCinnamon@klangman.json"
BK = Path.home() / "liquid-glass-project/backup" / f"blur-settings-{time.strftime('%Y%m%d-%H%M%S')}.json"

LIQUID_GLASS_DYNAMIC = 10
DUAL_KAWASE_DYNAMIC = 8
TINT = "rgb(18,18,24)"          # near-black, slightly cool, for the dark theme

DAILY = {
    # Generic effect (used by panels, notifications, Alt-Tab, OSD)
    "blurType": LIQUID_GLASS_DYNAMIC,
    "radius": 14,
    "opacity": 28,               # tint strength: keeps text readable on bright wallpapers
    "blendColor": TINT,
    "saturation": 100,
    # Liquid Glass shader, restrained
    "liquid-glass-strength": 0.35,
    "liquid-glass-edge-size": 18,
    "liquid-glass-rim-width": 4.0,
    "liquid-glass-falloff": 2.4,
    "liquid-glass-gloss": 0.45,
    "liquid-glass-backdrop-zoom": 1.0,
    "liquid-glass-shadow": 0.25,
    "liquid-glass-rgb-fringing": 0.04,
    "liquid-glass-texture-repeat": 1,  # Mirror: avoids smeared pixels at screen edges
    # Components
    "enable-panels-effects": True,
    "enable-notification-effects": True,
    "enable-appswitcher-effects": True,
    "enable-osd-effects": True,
    "enable-tooltips-effects": True,
    "enable-popup-effects": True,
    "enable-window-effects": False,   # no window is in the inclusion list anyway; saves work
    "enable-desktop-effects": False,
    # Menus: plain live blur (no refraction) + stronger tint for readable text
    "enable-popup-override": True,
    "popup-blurType": DUAL_KAWASE_DYNAMIC,
    "popup-radius": 20,
    "popup-opacity": 45,
    "popup-accent-opacity": 45,
    "popup-blendColor": TINT,
    # Tooltips: small, so plain blur
    "enable-tooltips-override": True,
    "tooltips-blurType": DUAL_KAWASE_DYNAMIC,
    "tooltips-radius": 10,
    "tooltips-opacity": 45,
    "tooltips-blendColor": TINT,
    # Behaviour
    "windows-opaque-maximized": True,
    "no-panel-effects-maximized": False,
}

d = json.loads(F.read_text())
missing = [k for k in DAILY if k not in d]
if missing:
    sys.exit(f"ABORT: keys not in settings file (schema changed?): {missing}")
BK.parent.mkdir(parents=True, exist_ok=True)
shutil.copy2(F, BK)
for k, v in DAILY.items():
    old = d[k]["value"]
    d[k]["value"] = v
    if old != v:
        print(f"  {k}: {old!r} -> {v!r}")
tmp = F.with_suffix(".json.tmp")
tmp.write_text(json.dumps(d, indent=4))
tmp.replace(F)
print(f"Backup of previous settings: {BK}")
