#!/usr/bin/python3 -I
# Test: load glass-idle as a module and ask what currently blocks idle/sleep, with and without the ignore list.
import importlib.machinery, importlib.util, os
path = os.path.expanduser('~/liquid-glass-project/scripts/glass-idle')
loader = importlib.machinery.SourceFileLoader('glass_idle', path)
spec = importlib.util.spec_from_loader('glass_idle', loader); gi = importlib.util.module_from_spec(spec); loader.exec_module(gi)
w = gi.Idle()
print('with ignore list', gi.ignore_list(), '-> sleep blocked by:', w.inhibited(gi.INHIBIT_SUSPEND), '| idle blocked by:', w.inhibited(gi.INHIBIT_IDLE))
gi.ignore_list = lambda: []
print('without ignore list -> sleep blocked by:', w.inhibited(gi.INHIBIT_SUSPEND))
print('blocker() now:', w.blocker())
