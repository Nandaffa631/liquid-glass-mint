#!/usr/bin/python3 -I
# While locked: tap Shift (types nothing) to show the unlock box, screenshot, then Escape to hide it again.
# Never types any text, never touches the password.
import subprocess, sys, time
from Xlib import display, X, XK
from Xlib.ext import xtest
out = sys.argv[1]
d = display.Display()
def tap(name):
    c = d.keysym_to_keycode(XK.string_to_keysym(name))
    xtest.fake_input(d, X.KeyPress, c); xtest.fake_input(d, X.KeyRelease, c); d.sync()
tap("Shift_L"); time.sleep(2.0)
subprocess.run(["gnome-screenshot", "-f", out], stderr=subprocess.DEVNULL)
time.sleep(0.3); tap("Escape")
print("shot", out)
