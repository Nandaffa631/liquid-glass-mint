// Moves the pointer to a few places and samples the eye's state there (pupil offset, lid, pupil size).
// Result in global.__lgEye after ~5 s; the pointer is put back.
(function () {
    const Clutter = imports.gi.Clutter, GLib = imports.gi.GLib, Mainloop = imports.mainloop;
    const AM = imports.ui.appletManager;
    let a = (AM.getRunningInstancesForUuid('menu@cinnamon.org') || [])[0];
    let child = a ? a._applet_icon_box.get_child() : null;
    let isArea = child && child.constructor && child.constructor.name;
    let [ex, ey] = child.get_transformed_position(); let [ew, eh] = child.get_transformed_size();
    let vd = Clutter.get_default_backend().get_default_seat().create_virtual_device(Clutter.InputDeviceType.POINTER_DEVICE);
    let move = (x, y) => vd.notify_absolute_motion(GLib.get_monotonic_time(), x, y);
    let [sx, sy] = global.get_pointer();
    let W = global.screen_width, H = global.screen_height;
    let spots = [['far left', 40, H / 2], ['far right', W - 40, H / 2], ['bottom', ex + ew / 2, H - 60], ['near', ex + ew / 2 + 60, ey + 40], ['on the eye', ex + ew / 2, ey + eh / 2]];
    let out = ['icon box child: ' + isArea + ' at ' + Math.round(ex) + ',' + Math.round(ey) + ' ' + Math.round(ew) + 'x' + Math.round(eh) + ', tooltip: ' + a._applet_tooltip_text];
    global.__lgEye = null;
    spots.forEach((s, i) => {
        Mainloop.timeout_add(150 + i * 900, () => { move(Math.round(s[1]), Math.round(s[2])); return false; });
        Mainloop.timeout_add(150 + i * 900 + 750, () => {
            out.push(s[0] + ': ' + (global.__lgEyeProbe ? global.__lgEyeProbe() : 'no probe'));
            return false;
        });
    });
    Mainloop.timeout_add(150 + spots.length * 900 + 200, () => { move(sx, sy); global.__lgEye = out.join(' || '); return false; });
    return 'started';
})();
