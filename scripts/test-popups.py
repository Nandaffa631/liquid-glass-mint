#!/usr/bin/python3 -I
# Test helper (user away): open the main menu (Super+Space) and the Control Center (click its top-bar
# icon), screenshot each, close with Escape, put the pointer back.
import subprocess, sys, time
from Xlib import display, X, XK
from Xlib.ext import xtest

out = sys.argv[1]; cc_x, cc_y = int(sys.argv[2]), int(sys.argv[3])
d = display.Display(); root = d.screen().root
p = root.query_pointer(); orig = (p.root_x, p.root_y)

def key(name, down):
    xtest.fake_input(d, X.KeyPress if down else X.KeyRelease, d.keysym_to_keycode(XK.string_to_keysym(name))); d.sync()
def tap(name): key(name, True); key(name, False)
def move(x, y): xtest.fake_input(d, X.MotionNotify, x=x, y=y); d.sync()
def click(x, y):
    move(x, y); time.sleep(0.15)
    xtest.fake_input(d, X.ButtonPress, 1); xtest.fake_input(d, X.ButtonRelease, 1); d.sync()
def shot(name): subprocess.run(["gnome-screenshot", "-f", f"{out}-{name}.png"], stderr=subprocess.DEVNULL)

move(683, 400); time.sleep(0.3)
key("Super_L", True); tap("space"); key("Super_L", False); time.sleep(1.2)
shot("menu"); tap("Escape"); time.sleep(0.6)
click(cc_x, cc_y); time.sleep(1.5)
shot("cc"); tap("Escape"); time.sleep(0.4)
move(*orig)
print("done, pointer restored to", orig)
