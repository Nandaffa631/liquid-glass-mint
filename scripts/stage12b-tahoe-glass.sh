#!/bin/bash
# Stage 12b: MacTahoe look + glass tuned toward ryohsuke1231/liquid-glass defaults.
#  - GTK + window decorations: MacTahoe-Dark
#  - Cinnamon (panel/menu) theme: LiquidGlass-Dark rebuilt from MacTahoe-Dark/cinnamon + our dock overrides
#  - Blur Cinnamon: clearer, white-tinted glass with stronger edge refraction (backup first)
set -euo pipefail
P="$HOME/liquid-glass-project"
BK="$(ls -d "$P"/backup/stage12-* | tail -1)"
BLUR="$HOME/.config/cinnamon/spices/BlurCinnamon@klangman/BlurCinnamon@klangman.json"
cp -a "$BLUR" "$BK/BlurCinnamon-before.json"

echo "== theme =="
NEW="$HOME/.themes/LiquidGlass-Dark"
rm -rf "$NEW"; mkdir -p "$NEW"
cp -a "$HOME/.themes/MacTahoe-Dark/cinnamon" "$NEW/cinnamon"
{ echo; echo "/* base: MacTahoe-Dark (vinceliuice, MIT) since stage 12 */"; cat "$P/theme/liquidglass-overrides.css"; } >> "$NEW/cinnamon/cinnamon.css"
cat > "$NEW/index.theme" <<'EOF'
[Desktop Entry]
Type=X-GNOME-Metatheme
Name=LiquidGlass-Dark
Comment=MacTahoe-Dark Cinnamon theme + liquid-glass-project dock overrides
Encoding=UTF-8

[X-GNOME-Metatheme]
GtkTheme=MacTahoe-Dark
MetacityTheme=MacTahoe-Dark
IconTheme=WhiteSur-dark
CursorTheme=WhiteSur-cursors
ButtonLayout=close,minimize,maximize:
EOF
gsettings set org.cinnamon.desktop.interface gtk-theme 'MacTahoe-Dark'
gsettings set org.gnome.desktop.interface gtk-theme 'MacTahoe-Dark'
gsettings set org.cinnamon.desktop.wm.preferences theme 'MacTahoe-Dark'

echo "== glass =="
python3 -I - "$BLUR" <<'EOF'
import json, sys
p = sys.argv[1]; d = json.load(open(p))
new = {
    # generic effect (panels, dock, OSD, notifications): liquid glass, dynamic
    "blurType": 10, "radius": 6, "opacity": 14, "blendColor": "rgb(255,255,255)", "saturation": 100,
    "liquid-glass-strength": 0.55,   # refraction (their ior 2.4 / displacement 10.5)
    "liquid-glass-edge-size": 26,    # wide bezel (their max_z 88)
    "liquid-glass-rim-width": 2.4,   # thin rim (their rim width 2.3)
    "liquid-glass-falloff": 3.6,     # squircle profile (their profile n 3.6)
    "liquid-glass-gloss": 0.25,      # mild glare (their specular/sheen 0, rim intensity 0.5)
    "liquid-glass-shadow": 0.5,      # inner edge darkening (their AO 0.65)
    "liquid-glass-rgb-fringing": 0.0,  # their chroma 0
    "liquid-glass-texture-repeat": 1,
    # menus stay a bit darker for readable text, but clearer than before
    "popup-blurType": 8, "popup-radius": 12, "popup-opacity": 38, "popup-accent-opacity": 38,
}
before = {k: d[k]["value"] for k in new if k in d}
for k, v in new.items():
    if k in d: d[k]["value"] = v
json.dump(d, open(p, "w"), indent=4)
for k in new: print(f"  {k}: {before.get(k)} -> {new[k]}")
EOF

dbus-send --session --dest=org.Cinnamon --type=method_call /org/Cinnamon org.Cinnamon.RestartCinnamon boolean:false || true
sleep 10
pgrep -x cinnamon >/dev/null && echo "cinnamon: running" || echo "cinnamon: NOT RUNNING"
grep "JS ERROR" "$HOME/.xsession-errors" | tail -3 || true
gnome-screenshot -f "$P/screenshots/stage12-desktop.png" 2>/dev/null || true
python3 -I "$P/scripts/test-super-space.py" "$P/screenshots/stage12-menu.png" || true
echo "Backup: $BK"
echo "STAGE 12b DONE"
