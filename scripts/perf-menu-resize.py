#!/usr/bin/python3 -I
# Open the main menu, grab its bottom-right resize corner and drag it in a circle for 4 s, then
# put the size back (Escape cancels a resize in Cinnamon) and close the menu.
# Needs Mac Dock FX debug frame logging; prints the frame stats logged during the drag.
import datetime, math, os, re, subprocess, sys, time
from Xlib import display, X, XK
from Xlib.ext import xtest
label = sys.argv[1]; cx, cy = int(sys.argv[2]), int(sys.argv[3]); HZ = int(sys.argv[4]) if len(sys.argv) > 4 else 120   # menu's bottom-right corner
LOG = os.path.expanduser("~/.xsession-errors")
d = display.Display(); root = d.screen().root
p = root.query_pointer(); orig = (p.root_x, p.root_y)
def tap(n):
    c = d.keysym_to_keycode(XK.string_to_keysym(n)); xtest.fake_input(d, X.KeyPress, c); xtest.fake_input(d, X.KeyRelease, c); d.sync()
def move(x, y): xtest.fake_input(d, X.MotionNotify, x=x, y=y); d.sync()
tap("Super_L"); time.sleep(1.5)
move(cx - 3, cy - 3); time.sleep(0.3)
xtest.fake_input(d, X.ButtonPress, 1); d.sync(); time.sleep(0.1)
t0 = time.time(); n = 0
while time.time() - t0 < 4.0:
    a = 2 * math.pi * n / (90 * HZ / 120)
    move(int(cx - 3 + 60 + 60 * math.cos(a) - 60), int(cy - 3 + 40 * math.sin(a))); n += 1; time.sleep(1 / HZ)
t1 = time.time()
move(cx - 3, cy - 3); time.sleep(0.1)
xtest.fake_input(d, X.ButtonRelease, 1); d.sync(); time.sleep(0.3)
tap("Escape"); time.sleep(0.5); move(*orig)
time.sleep(1.3)
pat = re.compile(r"Gjs-Message: (\d\d:\d\d:\d\d\.\d+).*mdfx frames n=(\d+) p50=([\d.]+)ms p95=([\d.]+)ms max=([\d.]+)ms >25ms=(\d+)")
day = datetime.date.today(); rows = []
for line in open(LOG, errors="replace"):
    m = pat.search(line)
    if not m: continue
    ts = datetime.datetime.combine(day, datetime.datetime.strptime(m.group(1), "%H:%M:%S.%f").time()).timestamp()
    if t0 + 1.0 <= ts <= t1 + 0.2:     # 1 s windows fully inside the drag
        rows.append(f"n={m.group(2)} p50={m.group(3)} p95={m.group(4)} max={m.group(5)} >25ms={m.group(6)}")
print(f"[{label}] moves={n}:", " | ".join(rows) or "no stats")
