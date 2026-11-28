// Logs every width/x/y/opacity change of the dock panel actor with the JS call stack (read-only).
(function () {
    const GLib = imports.gi.GLib;
    let p = Main.panelManager.panels.find(q => q && q.panelPosition == 1);
    if (global.__lgW) global.__lgW.ids.forEach(id => { try { global.__lgW.actor.disconnect(id); } catch (e) {} });
    global.__lgW = { rows: [], ids: [], actor: p.actor, t0: GLib.get_monotonic_time() / 1000 };
    ['notify::width', 'notify::x', 'notify::y', 'notify::opacity'].forEach(sig => {
        global.__lgW.ids.push(p.actor.connect(sig, () => {
            let st = (new Error()).stack.split('\n').slice(1, 7)
                .map(l => l.replace(/@.*\/([^/]+)$/, '@$1')).join(' < ');
            global.__lgW.rows.push(Math.round(GLib.get_monotonic_time() / 1000 - global.__lgW.t0) + 'ms ' + sig.slice(8) +
                ' x=' + Math.round(p.actor.x) + ' w=' + Math.round(p.actor.width) + ' y=' + p.actor.y.toFixed(1) +
                ' op=' + p.actor.opacity + ' | ' + st);
        }));
    });
    return 'logging';
})();
