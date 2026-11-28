#!/usr/bin/python3 -I
# Click once at x y (XTest), then put the pointer back and take a screenshot.
import subprocess, sys, time
from Xlib import display, X
from Xlib.ext import xtest
x, y, out = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
d = display.Display(); p = d.screen().root.query_pointer(); orig = (p.root_x, p.root_y)
xtest.fake_input(d, X.MotionNotify, x=x, y=y); d.sync(); time.sleep(0.2)
xtest.fake_input(d, X.ButtonPress, 1); xtest.fake_input(d, X.ButtonRelease, 1); d.sync()
time.sleep(1.0)
xtest.fake_input(d, X.MotionNotify, x=orig[0], y=orig[1]); d.sync(); time.sleep(0.5)
subprocess.run(["gnome-screenshot", "-f", out], stderr=subprocess.DEVNULL)
print("clicked", x, y)
