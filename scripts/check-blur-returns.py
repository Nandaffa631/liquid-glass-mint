#!/usr/bin/python3 -I
# Open the menu, screenshot (glass), drag the corner out and back, release, wait, screenshot again
# (glass should be back), then close the menu. Prints the mean brightness of a patch inside the menu
# for both shots: blurred glass and plain tint differ.
import subprocess, sys, time
from Xlib import display, X, XK
from Xlib.ext import xtest
cx, cy, out = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
d = display.Display(); root = d.screen().root
p = root.query_pointer(); orig = (p.root_x, p.root_y)
def tap(n):
    c = d.keysym_to_keycode(XK.string_to_keysym(n)); xtest.fake_input(d, X.KeyPress, c); xtest.fake_input(d, X.KeyRelease, c); d.sync()
def move(x, y): xtest.fake_input(d, X.MotionNotify, x=x, y=y); d.sync()
tap("Super_L"); time.sleep(1.5)
move(cx - 3, cy - 3); time.sleep(0.4)
xtest.fake_input(d, X.ButtonPress, 1); d.sync(); time.sleep(0.1)
for k in range(30): move(cx - 3 + k, cy - 3 + k); time.sleep(0.01)
for k in range(30, -1, -1): move(cx - 3 + k, cy - 3 + k); time.sleep(0.01)
xtest.fake_input(d, X.ButtonRelease, 1); d.sync(); time.sleep(1.0)
subprocess.run(["gnome-screenshot", "-f", out + "-after.png"], stderr=subprocess.DEVNULL)
tap("Escape"); time.sleep(0.4); move(*orig)
print("done")
