#!/usr/bin/env python3
# Test helper: a small window that offers one file (argv[1]) as a drag source, at x=300,y=300, for 25 s.
import sys
import gi
gi.require_version("Gdk", "3.0")
gi.require_version("Gtk", "3.0")
from gi.repository import Gdk, Gio, GLib, Gtk

uri = Gio.File.new_for_path(sys.argv[1]).get_uri()
win = Gtk.Window(title="drag-source-test")
win.set_default_size(160, 80)
win.move(300, 300)
win.set_keep_above(True)
lbl = Gtk.Label(label="drag me")
ev = Gtk.EventBox()
ev.add(lbl)
win.add(ev)
ev.drag_source_set(Gdk.ModifierType.BUTTON1_MASK, [], Gdk.DragAction.COPY)
ev.drag_source_add_uri_targets()
ev.connect("drag-data-get", lambda w, ctx, data, info, t: data.set_uris([uri]))
win.connect("destroy", Gtk.main_quit)
win.show_all()
GLib.timeout_add_seconds(25, Gtk.main_quit)
Gtk.main()
