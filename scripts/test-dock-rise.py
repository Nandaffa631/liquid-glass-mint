#!/usr/bin/python3 -I
# Dock reveal test: a maximized test terminal hides the dock; touching the bottom edge reveals it.
# Screenshots while it rises and after it settles; then the pointer leaves and the dock hides again.
import subprocess, sys, time
from Xlib import display, X
from Xlib.ext import xtest
out = sys.argv[1]
d = display.Display(); root = d.screen().root
p = root.query_pointer(); orig = (p.root_x, p.root_y)
def move(x, y): xtest.fake_input(d, X.MotionNotify, x=x, y=y); d.sync()
def shot(n): subprocess.run(["gnome-screenshot", "-f", f"{out}-{n}.png"], stderr=subprocess.DEVNULL)
term = subprocess.Popen(["gnome-terminal", "--wait", "--maximize", "--title=dock-rise-test", "--", "sleep", "40"],
                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
move(683, 400); time.sleep(3.5)
shot("hidden")
move(683, 767)                        # touch the bottom edge
time.sleep(0.12); shot("rising")
time.sleep(1.0); shot("shown")
move(683, 300); time.sleep(2.0); shot("hidden-again")
term.terminate(); subprocess.run(["pkill", "-f", "sleep 40"], stderr=subprocess.DEVNULL)
move(*orig)
print("done")
