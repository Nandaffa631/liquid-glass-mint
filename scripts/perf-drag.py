#!/usr/bin/python3 -I
# Performance probe: open a throw-away terminal window, Alt+drag it in circles for a few seconds
# (60 moves/s), and report Cinnamon's CPU use and GPU busy during the drag. Also measures how long
# each X motion round-trip takes as a rough stutter signal. Closes the window afterwards.
import math, os, subprocess, sys, time
from Xlib import display, X, XK
from Xlib.ext import xtest

label = sys.argv[1] if len(sys.argv) > 1 else "run"
DUR = float(sys.argv[2]) if len(sys.argv) > 2 else 5.0
d = display.Display(); root = d.screen().root
p = root.query_pointer(); orig = (p.root_x, p.root_y)

term = subprocess.Popen(["gnome-terminal", "--wait", "--title=perf-drag-test", "--geometry=70x18+380+220", "--", "sleep", "90"],
                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(2.5)

def cinnamon_pid():
    return int(subprocess.run(["pgrep", "-x", "cinnamon"], capture_output=True, text=True).stdout.split()[0])
def proc_ticks(pid):
    f = open(f"/proc/{pid}/stat").read().rsplit(")", 1)[1].split()
    return int(f[11]) + int(f[12])
def gpu(): return int(open("/sys/class/drm/card1/device/gpu_busy_percent").read())
HZ = os.sysconf("SC_CLK_TCK"); pid = cinnamon_pid()

alt = d.keysym_to_keycode(XK.string_to_keysym("Alt_L"))
cx, cy, r = 650, 380, 140
xtest.fake_input(d, X.MotionNotify, x=cx + r, y=cy); d.sync(); time.sleep(0.2)
xtest.fake_input(d, X.KeyPress, alt); xtest.fake_input(d, X.ButtonPress, 1); d.sync(); time.sleep(0.15)

t0 = time.time(); c0 = proc_ticks(pid); gsum = gn = 0; lat = []
n = 0
while time.time() - t0 < DUR:
    a = 2 * math.pi * n / 120.0
    s = time.time()
    xtest.fake_input(d, X.MotionNotify, x=int(cx + r * math.cos(a)), y=int(cy + r * math.sin(a))); d.sync()
    root.query_pointer()            # round-trip through the X server
    lat.append((time.time() - s) * 1000)
    if n % 6 == 0: gsum += gpu(); gn += 1
    n += 1
    time.sleep(max(0, 1 / 60 - (time.time() - s)))
el = time.time() - t0; c1 = proc_ticks(pid)
xtest.fake_input(d, X.ButtonRelease, 1); xtest.fake_input(d, X.KeyRelease, alt); d.sync()
xtest.fake_input(d, X.MotionNotify, x=orig[0], y=orig[1]); d.sync()
term.terminate()
subprocess.run(["pkill", "-f", "sleep 90"], stderr=subprocess.DEVNULL)
lat.sort()
print(f"[{label}] moves={n} in {el:.1f}s  cinnamon CPU={100*(c1-c0)/HZ/el:.0f}% of one core  "
      f"GPU avg={gsum//max(gn,1)}%  x-roundtrip p50={lat[len(lat)//2]:.1f}ms p95={lat[int(len(lat)*.95)]:.1f}ms max={lat[-1]:.1f}ms")
