// Moves the pointer to the bottom edge (reveals the dock), or back to a saved spot. Arg: 'reveal' | 'restore'.
(function (what) {
    const Clutter = imports.gi.Clutter, GLib = imports.gi.GLib;
    let vd = Clutter.get_default_backend().get_default_seat().create_virtual_device(Clutter.InputDeviceType.POINTER_DEVICE);
    if (what === 'reveal') {
        global.__lgSavedPtr = global.get_pointer();
        vd.notify_absolute_motion(GLib.get_monotonic_time(), Math.round(global.screen_width / 2) - 200, global.screen_height - 1);
        return 'revealing';
    }
    let p = global.__lgSavedPtr || [global.screen_width / 2, global.screen_height / 2];
    vd.notify_absolute_motion(GLib.get_monotonic_time(), p[0], p[1]);
    return 'restored';
})(WHAT);
