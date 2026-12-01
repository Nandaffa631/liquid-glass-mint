// Drags from the test source window onto the LocalSend card with a virtual pointer, then puts the pointer back.
// The card's screen rect comes from ~/.cache/glass-widgets/localsend.json (written by the desklet).
(function () {
    const Clutter = imports.gi.Clutter, GLib = imports.gi.GLib, Mainloop = imports.mainloop;
    let wins = global.get_window_actors().map(a => a.meta_window);
    let src = wins.find(w => w.get_title() === 'drag-source-test');
    let rects = {};
    try { rects = JSON.parse(imports.byteArray.toString(GLib.file_get_contents(GLib.get_user_cache_dir() + '/glass-widgets/localsend.json')[1])); } catch (e) {}
    let d = Object.values(rects)[0];
    if (!src || !d) return 'missing: src=' + !!src + ' card=' + !!d;
    let s = src.get_frame_rect();
    let vd = Clutter.get_default_backend().get_default_seat().create_virtual_device(Clutter.InputDeviceType.POINTER_DEVICE);
    let t = () => GLib.get_monotonic_time();
    let [sx, sy] = global.get_pointer();
    let x0 = s.x + s.width / 2, y0 = s.y + s.height / 2, x1 = d.x + d.w / 2, y1 = d.y + d.h / 2;
    vd.notify_absolute_motion(t(), x0, y0);
    Mainloop.timeout_add(300, () => { vd.notify_button(t(), Clutter.BUTTON_PRIMARY, Clutter.ButtonState.PRESSED); return false; });
    for (let i = 1; i <= 30; i++) {
        Mainloop.timeout_add(400 + i * 40, () => { vd.notify_absolute_motion(t(), Math.round(x0 + (x1 - x0) * i / 30), Math.round(y0 + (y1 - y0) * i / 30)); return false; });
    }
    Mainloop.timeout_add(400 + 31 * 40 + 500, () => { vd.notify_button(t(), Clutter.BUTTON_PRIMARY, Clutter.ButtonState.RELEASED); return false; });
    Mainloop.timeout_add(400 + 31 * 40 + 1500, () => { vd.notify_absolute_motion(t(), sx, sy); return false; });
    return 'dragging from ' + [Math.round(x0), Math.round(y0)] + ' to ' + [Math.round(x1), Math.round(y1)] + ' (card ' + [d.x, d.y, d.w, d.h].join(',') + ')';
})();
