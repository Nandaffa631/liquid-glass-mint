#!/usr/bin/python3 -I
# Test helper: move the pointer onto one dock icon, hold it still, then put the pointer back.
# Uses the X XTest extension (python3-xlib). Takes screenshots of the dock while hovering.
import subprocess, sys, time
from Xlib import display
from Xlib.ext import xtest
from Xlib import X

x, y, hold = int(sys.argv[1]), int(sys.argv[2]), float(sys.argv[3])
out = sys.argv[4]
d = display.Display()
root = d.screen().root
p = root.query_pointer()
orig = (p.root_x, p.root_y)

def move(px, py):
    xtest.fake_input(d, X.MotionNotify, x=px, y=py)
    d.sync()

# approach from above like a person would, in small steps
for i in range(12):
    move(x, y - 120 + i * 10)
    time.sleep(0.02)
move(x, y)
t0 = time.time(); n = 0
while time.time() - t0 < hold:
    if out == "none":
        time.sleep(0.1); continue
    subprocess.run(["gnome-screenshot", "-f", f"{out}-{n}.png"], stderr=subprocess.DEVNULL)
    n += 1
move(*orig)
print("pointer restored to", orig, "screenshots:", n)
