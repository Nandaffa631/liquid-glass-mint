#!/usr/bin/python3 -I
# Visual check: open the menu, screenshot, drag the bottom-right corner 80 px right/down, screenshot
# while still holding, then Escape + release and close the menu.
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
subprocess.run(["gnome-screenshot", "-f", out + "-open.png"], stderr=subprocess.DEVNULL)
move(cx - 3, cy - 3); time.sleep(0.4)
xtest.fake_input(d, X.ButtonPress, 1); d.sync(); time.sleep(0.15)
for k in range(40):
    move(cx - 3 + 2 * k, cy - 3 + 2 * k); time.sleep(0.01)
time.sleep(0.4)
subprocess.run(["gnome-screenshot", "-f", out + "-drag.png"], stderr=subprocess.DEVNULL)
move(cx - 3, cy - 3); time.sleep(0.2)
xtest.fake_input(d, X.ButtonRelease, 1); d.sync(); time.sleep(0.3)
tap("Escape"); time.sleep(0.4); move(*orig)
print("done")
