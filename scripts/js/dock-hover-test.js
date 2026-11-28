// Automated dock hover test (moves the real pointer with a Clutter virtual device, then puts it back).
// Records every painted frame: dock panel geometry and the first icons' scale/translation, per phase.
// Result in global.__lgHT.result (JSON) after ~7.5 s.
(function () {
    const Clutter = imports.gi.Clutter, GLib = imports.gi.GLib, Mainloop = imports.mainloop;
    const AM = imports.ui.appletManager;
    if (global.__lgHT && global.__lgHT.paintId) global.stage.disconnect(global.__lgHT.paintId);
    let p = Main.panelManager.panels.find(q => q && q.panelPosition == 1);
    let a = (AM.getRunningInstancesForUuid('grouped-window-list@cinnamon.org') || []).find(q => q.panel === p);
    let ws = a ? a.workspaces.find(w => w && w.appGroups && w.appGroups.length) : null;
    let items = ws ? ws.appGroups.map(g => g.actor) : [];
    let H = global.screen_height, W = global.screen_width;
    let vd = Clutter.get_default_backend().get_default_seat().create_virtual_device(Clutter.InputDeviceType.POINTER_DEVICE);
    let move = (x, y) => vd.notify_absolute_motion(GLib.get_monotonic_time(), x, y);
    let [sx, sy] = global.get_pointer();
    let st = { rows: [], phase: 'start', t0: GLib.get_monotonic_time() / 1000, done: false };
    global.__lgHT = st;
    st.paintId = global.stage.connect('after-paint', () => {
        let t = Math.round(GLib.get_monotonic_time() / 1000 - st.t0);
        let [x, y] = global.get_pointer();
        st.rows.push({ t, ph: st.phase, px: x, py: y, x: Math.round(p.actor.x), w: Math.round(p.actor.width),
            y: +p.actor.y.toFixed(1), op: p.actor.opacity,
            s: items.slice(0, 11).map(it => +it.scale_x.toFixed(3)), tx: items.slice(0, 11).map(it => Math.round(it.translation_x)) });
    });
    // dock geometry for the path (use the pill's centre line; fall back to the bottom area)
    let dockL = p.actor.x + 30, dockR = p.actor.x + p.actor.width - 30;
    let cy = Math.round(p.actor.y + p.actor.height / 2);
    if (p.actor.opacity < 100 || p.actor.y > H - 20) cy = H - 40;
    let steps = [];
    let at = 0;
    let add = (dt, phase, x, y) => { at += dt; steps.push({ at, phase, x: Math.round(x), y: Math.round(y) }); };
    add(0, 'edge', W / 2, H - 1);                        // touch the bottom edge (reveal trigger)
    add(700, 'enter', W / 2, cy);                         // up onto the dock
    for (let i = 0; i <= 50; i++) add(60, 'sweep', dockL + (dockR - dockL) * i / 50, cy);
    let holdX = items.length > 2 ? (() => { let x = 0; for (let q = items[2]; q && q !== p.actor; q = q.get_parent()) x += q.x; return p.actor.x + x + items[2].width / 2; })() : W / 2;
    add(60, 'hold', holdX, cy);                            // still over one icon for 1 s
    add(1000, 'back', holdX, cy);
    for (let i = 0; i <= 20; i++) add(60, 'back', holdX + (dockL - holdX) * i / 20, cy);
    add(60, 'out', W / 2, 300);                            // leave the dock
    add(1000, 'restore', sx, sy);
    steps.forEach(s => Mainloop.timeout_add(Math.max(1, s.at), () => { st.phase = s.phase; move(s.x, s.y); return false; }));
    Mainloop.timeout_add(at + 300, () => {
        global.stage.disconnect(st.paintId); st.paintId = 0;
        move(sx, sy);
        // summary per phase
        let byPh = {};
        st.rows.forEach(r => { (byPh[r.ph] = byPh[r.ph] || []).push(r); });
        let sum = {};
        for (let ph in byPh) {
            let rs = byPh[ph];
            let geo = 0, flips = 0;
            for (let i = 1; i < rs.length; i++) {
                if (Math.abs(rs[i].x - rs[i - 1].x) > 1 || Math.abs(rs[i].w - rs[i - 1].w) > 1 || Math.abs(rs[i].y - rs[i - 1].y) > 1) geo++;
            }
            // icon scale direction flips while the pointer does not move (oscillation)
            for (let k = 0; k < (rs[0] ? rs[0].s.length : 0); k++) {
                let prev = 0;
                for (let i = 1; i < rs.length; i++) {
                    if (rs[i].px !== rs[i - 1].px || rs[i].py !== rs[i - 1].py) { prev = 0; continue; }
                    let d = rs[i].s[k] - rs[i - 1].s[k];
                    if (Math.abs(d) < 0.004) continue;
                    let sgn = Math.sign(d);
                    if (prev && sgn !== prev) flips++;
                    prev = sgn;
                }
            }
            let ws2 = rs.map(r => r.w), xs = rs.map(r => r.x), ys = rs.map(r => r.y);
            sum[ph] = { frames: rs.length, geometryChanges: geo, scaleFlipsWhileStill: flips,
                width: [Math.min(...ws2), Math.max(...ws2)], x: [Math.min(...xs), Math.max(...xs)], y: [Math.min(...ys), Math.max(...ys)],
                maxScale: Math.max(...rs.map(r => Math.max(...r.s))) };
        }
        st.result = JSON.stringify(sum);
        st.done = true;
        return false;
    });
    return 'started: path ' + steps.length + ' steps, ' + at + ' ms, dock ' + Math.round(dockL) + '..' + Math.round(dockR) + ' y ' + cy + ', icons ' + items.length;
})();
