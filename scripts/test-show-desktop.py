#!/usr/bin/python3 -I
# Press Super+D (show desktop), count minimized windows, press it again, count again.
import os, subprocess, time
from Xlib import display, X, XK
from Xlib.ext import xtest
d = display.Display()
def key(name, down):
    xtest.fake_input(d, X.KeyPress if down else X.KeyRelease, d.keysym_to_keycode(XK.string_to_keysym(name))); d.sync()
def super_d():
    key("Super_L", True); time.sleep(0.05); key("d", True); key("d", False); time.sleep(0.05); key("Super_L", False)
def hidden():
    out = subprocess.run(["bash", os.path.expanduser("~/liquid-glass-project/scripts/list-windows.sh")], capture_output=True, text=True).stdout
    lines = [l for l in out.splitlines() if l.startswith("0x")]
    return sum("HIDDEN" in l for l in lines), len(lines)
print("before      hidden/total:", hidden())
super_d(); time.sleep(1.2); print("after Super+D:", hidden())
super_d(); time.sleep(1.2); print("after again  :", hidden())
