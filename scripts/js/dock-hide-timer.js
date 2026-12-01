// Measures how long the dock stays up after the pointer leaves it, over a maximized window.
// Reveal: pointer to the bottom edge; leave: pointer to the screen centre; result in global.__lgHideMs.
(function () {
    const Clutter = imports.gi.Clutter, GLib = imports.gi.GLib, Mainloop = imports.mainloop;
    let p = Main.panelManager.panels.find(q => q && q.panelPosition == 1);
    let vd = Clutter.get_default_backend().get_default_seat().create_virtual_device(Clutter.InputDeviceType.POINTER_DEVICE);
    let move = (x, y) => vd.notify_absolute_motion(GLib.get_monotonic_time(), x, y);
    let [sx, sy] = global.get_pointer();
    global.__lgHideMs = null;
    move(Math.round(global.screen_width / 2), global.screen_height - 1);          // reveal
    Mainloop.timeout_add(1500, () => {
        let t0 = GLib.get_monotonic_time() / 1000;
        move(Math.round(global.screen_width / 2), Math.round(global.screen_height / 2));   // leave
        let id = Mainloop.timeout_add(25, () => {
            let t = GLib.get_monotonic_time() / 1000 - t0;
            if (p.actor.opacity < 128 || t > 12000) {
                global.__lgHideMs = Math.round(t) + ' ms (opacity ' + p.actor.opacity + ')';
                move(sx, sy);
                return false;
            }
            return true;
        });
        return false;
    });
    return 'running; dock opacity at start ' + p.actor.opacity;
})();
