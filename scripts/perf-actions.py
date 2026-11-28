#!/usr/bin/python3 -I
# Frame hitches per user action (needs Mac Dock FX debug frame logging, 1 s windows).
#   menu  : tap Super, wait, Escape (x5)
#   grab  : start an Alt+drag on a test window, move for 1 s, release (x5)
#   open  : open and close a small terminal window (x3)
# Reports frames slower than 25 ms and 50 ms, and the worst frame, for each action.
import datetime, math, os, re, subprocess, sys, time
from Xlib import display, X, XK
from Xlib.ext import xtest

label = sys.argv[1]
MODES = (sys.argv[2] if len(sys.argv) > 2 else "menu,grab,open").split(",")
LOG = os.path.expanduser("~/.xsession-errors")
d = display.Display(); root = d.screen().root
p = root.query_pointer(); orig = (p.root_x, p.root_y)
kc = lambda n: d.keysym_to_keycode(XK.string_to_keysym(n))
def key(n, down): xtest.fake_input(d, X.KeyPress if down else X.KeyRelease, kc(n)); d.sync()
def tap(n): key(n, True); key(n, False)
def move(x, y): xtest.fake_input(d, X.MotionNotify, x=x, y=y); d.sync()

def stats(t0, t1):
    out = []
    pat = re.compile(r"Gjs-Message: (\d\d:\d\d:\d\d\.\d+).*mdfx frames n=(\d+).*max=([\d.]+)ms >25ms=(\d+) >50ms=(\d+)")
    day = datetime.date.today()
    for line in open(LOG, errors="replace"):
        m = pat.search(line)
        if not m: continue
        ts = datetime.datetime.combine(day, datetime.datetime.strptime(m.group(1), "%H:%M:%S.%f").time()).timestamp()
        if t0 <= ts <= t1 + 1.2:
            out.append((float(m.group(3)), int(m.group(4)), int(m.group(5))))
    if not out: return "no frames logged"
    return f">25ms={sum(o[1] for o in out)}  >50ms={sum(o[2] for o in out)}  worst={max(o[0] for o in out):.0f}ms"

move(683, 450); time.sleep(0.5)
# menu
t0 = time.time()
for i in range(5 if "menu" in MODES else 0):
    tap("Super_L"); time.sleep(1.0); tap("Escape"); time.sleep(0.8)
if "menu" in MODES: print(f"[{label}] menu x5 : {stats(t0, time.time())}")

# window grab
if "grab" not in MODES and "open" not in MODES: move(*orig); sys.exit(0)
term = subprocess.Popen(["gnome-terminal", "--wait", "--title=perf-grab", "--geometry=60x14+430+260", "--", "sleep", "120"],
                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(3)
time.sleep(1.2)
t0 = time.time()
for i in range(5):
    move(650, 380); time.sleep(0.2)
    key("Alt_L", True); xtest.fake_input(d, X.ButtonPress, 1); d.sync()
    for k in range(60):
        a = 2 * math.pi * k / 60; move(int(650 + 90 * math.cos(a) - 90), int(380 + 90 * math.sin(a))); time.sleep(1 / 60)
    xtest.fake_input(d, X.ButtonRelease, 1); d.sync(); key("Alt_L", False); time.sleep(0.8)
print(f"[{label}] grab x5 : {stats(t0, time.time())}")
term.terminate(); subprocess.run(["pkill", "-f", "sleep 120"], stderr=subprocess.DEVNULL); time.sleep(1.5)

# window open/close
t0 = time.time()
for i in range(3):
    w = subprocess.Popen(["gnome-terminal", "--wait", "--geometry=50x10+500+300", "--", "sleep", "3"],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    w.wait(); time.sleep(0.8)
print(f"[{label}] open x3 : {stats(t0, time.time())}")
move(*orig)
