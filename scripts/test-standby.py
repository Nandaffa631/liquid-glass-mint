#!/usr/bin/python3 -I
# Test helper: open StandBy by hand, screenshot each of the 4 faces (Right arrow between them; the 6th press
# comes back to the first face so the saved face is unchanged), then leave with Escape.
import subprocess, sys, time, os
from Xlib import display, X, XK
from Xlib.ext import xtest
out = sys.argv[1]
d = display.Display()
def tap(name):
    kc = d.keysym_to_keycode(XK.string_to_keysym(name))
    xtest.fake_input(d, X.KeyPress, kc); xtest.fake_input(d, X.KeyRelease, kc); d.sync()
def shot(n): subprocess.run(["gnome-screenshot", "-f", f"{out}-{n}.png"], stderr=subprocess.DEVNULL)
p = subprocess.Popen([os.path.expanduser("~/.local/bin/glass-standby")])
time.sleep(4.5)
for i, face in enumerate(["glass", "widgets", "glassdial", "analog", "bold", "aurora"]):
    shot(face)
    tap("Right"); time.sleep(1.6)
tap("Escape"); time.sleep(1.0)
print("standby exited:", p.poll() is not None)
