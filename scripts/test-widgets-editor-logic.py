#!/usr/bin/python3 -I
# Test the Widgets editor's save logic without clicking anything on screen: load the editor module, call
# save() with a two-column layout plus one new widget, check Cinnamon's enabled-desklets and the new
# instance's settings file, then restore the original layout exactly.
import importlib.machinery, importlib.util, json, os, time
from gi.repository import Gio, GLib

path = os.path.expanduser('~/.local/bin/glass-widgets-editor')
loader = importlib.machinery.SourceFileLoader('editor', path)
spec = importlib.util.spec_from_loader('editor', loader); ed = importlib.util.module_from_spec(spec); loader.exec_module(ed)

s = Gio.Settings.new('org.cinnamon')
orig = list(s.get_strv('enabled-desklets')); orig_next = s.get_int('next-desklet-id')
print('before :', orig, 'next id', orig_next)

app = ed.Editor.__new__(ed.Editor)          # no window: only the save logic
app.settings = s
app.js = lambda code: None
app.send_layout = lambda dirty=False: None
cur = ed.Editor.current(app)
print('current:', cur)
two = []
for i, it in enumerate(cur):
    two.append({'id': it['id'], 'kind': it['kind'], 'x': 1040 if i % 2 == 0 else 724, 'y': 48 + (i // 2) * 230})
two.append({'id': None, 'kind': 'clock', 'x': 24, 'y': 48})   # a new widget
ed.Editor.save(app, two)
time.sleep(0.5)
after = list(s.get_strv('enabled-desklets'))
print('after  :', after, 'next id', s.get_int('next-desklet-id'))
new = [e for e in after if e.split(':')[1] not in {c['id'] for c in cur}]
ok = len(after) == len(cur) + 1 and len(new) == 1
if new:
    inst = new[0].split(':')[1]
    conf = os.path.join(ed.SPICES, inst + '.json')
    kind = json.load(open(conf))['kind']['value']
    print('new instance', inst, 'kind', kind)
    ok = ok and kind == 'clock'
moved = all(any(e == f"{ed.UUID}:{t['id']}:{t['x']}:{t['y']}" for e in after) for t in two if t['id'])
print('positions written:', moved)
print('RESULT:', 'PASS' if ok and moved else 'FAIL')
time.sleep(3)   # let Cinnamon show it briefly
s.set_strv('enabled-desklets', orig); s.set_int('next-desklet-id', s.get_int('next-desklet-id'))
Gio.Settings.sync()
if new:
    try: os.remove(conf)
    except OSError: pass
print('restored:', list(s.get_strv('enabled-desklets')) == orig)
