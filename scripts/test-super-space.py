#!/usr/bin/python3 -I
# Test helper: press Super+Space via XTest, screenshot, then press Escape to close whatever opened.
import subprocess, sys, time
from Xlib import display, X, XK
from Xlib.ext import xtest

out = sys.argv[1]
d = display.Display()
def key(sym, down):
    xtest.fake_input(d, X.KeyPress if down else X.KeyRelease, d.keysym_to_keycode(sym)); d.sync()
SUPER, SPACE, ESC = XK.string_to_keysym("Super_L"), XK.string_to_keysym("space"), XK.string_to_keysym("Escape")
key(SUPER, True); time.sleep(0.05); key(SPACE, True); time.sleep(0.05); key(SPACE, False); time.sleep(0.05); key(SUPER, False)
time.sleep(1.2)
subprocess.run(["gnome-screenshot", "-f", out], stderr=subprocess.DEVNULL)
key(ESC, True); key(ESC, False)
print("pressed Super+Space, screenshot:", out)
