#!/usr/bin/python3 -I
# Dock reveal debug: same as test-dock-rise.py, but samples the bottom panel's y/opacity/scale over time
# through org.Cinnamon.Eval so we can see where the dock really is while it rises.
import subprocess, sys, time
from Xlib import display, X
from Xlib.ext import xtest
d = display.Display(); root = d.screen().root
p = root.query_pointer(); orig = (p.root_x, p.root_y)
def move(x, y): xtest.fake_input(d, X.MotionNotify, x=x, y=y); d.sync()
JS = ("imports.ui.main.panelManager.panels.filter(x=>x).map(x=>[x.panelId,Math.round(x.actor.y),x.actor.height,"
      "x.actor.opacity,x.actor.scale_x.toFixed(2),x.actor.visible].join(',')).join(' | ')")
def sample(tag):
    r = subprocess.run(["gdbus", "call", "--session", "--dest", "org.Cinnamon", "--object-path", "/org/Cinnamon",
                        "--method", "org.Cinnamon.Eval", JS], capture_output=True, text=True)
    print(f"{tag:>8}: {r.stdout.strip() or r.stderr.strip()}", flush=True)
term = subprocess.Popen(["gnome-terminal", "--wait", "--maximize", "--title=dock-rise-test", "--", "sleep", "45"],
                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
move(683, 400); time.sleep(3.5)
for cycle in (1, 2):
    sample(f"c{cycle} hid")
    move(683, 767); t0 = time.time()
    for _ in range(5):
        time.sleep(0.06); sample(f"c{cycle} +{time.time()-t0:.2f}s")
    time.sleep(0.5); sample(f"c{cycle} up")
    if cycle == 2:
        subprocess.run(["gnome-screenshot", "-f", sys.argv[1] + "-shown2.png"], stderr=subprocess.DEVNULL)
    move(683, 300); time.sleep(2.2)
sample("rehidden")
term.terminate(); subprocess.run(["pkill", "-f", "sleep 45"], stderr=subprocess.DEVNULL)
move(*orig)
print("done")
