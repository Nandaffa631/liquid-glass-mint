// Read-only: the centered dock extension's own per-panel state, through its loaded module.
(function () {
    const E = imports.ui.extension;
    const FU = imports.misc.fileUtils;
    let ext = E.getExtension('centered-cinnamon-dock@mostlynick3');
    if (!ext) return 'extension object not found';
    let keys = Object.keys(ext).join(',');
    let mod = (ext.moduleIndex !== undefined) ? FU.getModuleByIndex(ext.moduleIndex) : null;
    if (!mod) return 'no module; ext keys: ' + keys;
    let out = ['ext keys: ' + keys, 'module has: ' + ['panelStates', 'pointerWatcher', 'hasMaximizedOrFullscreenWindow', 'toggleAutoHide', 'showPanel', 'hidePanel'].map(k => k + '=' + typeof mod[k]).join(' ')];
    let ps = mod.panelStates || {};
    for (let id in ps) {
        let s = ps[id];
        out.push('panel ' + id + ': ' + ['isEnabled', 'isHidden', 'isHiding', 'isShowing', 'isAnimating', 'lgRising', 'lgSunk', 'location', 'originalY', 'originalX', 'lastWidth', 'previousWidth'].map(k => k + '=' + s[k]).join(' ') + ' hideDelayTimeout=' + !!s.hideDelayTimeout);
    }
    let p = Main.panelManager.panels.find(q => q && q.panelPosition == 1);
    try { out.push('hasMaximizedOrFullscreenWindow(dock)=' + mod.hasMaximizedOrFullscreenWindow(p) + ' focus=' + (global.display.focus_window ? global.display.focus_window.get_wm_class() + ' max=' + global.display.focus_window.get_maximized() : '-')); } catch (e) { out.push('ERR ' + e); }
    try { out.push('settings bottom: ' + JSON.stringify(mod.getPanelSettings ? mod.getPanelSettings('monitor0_bottom') : 'n/a')); } catch (e) { out.push('ERR settings ' + e); }
    return out.join(' || ');
})();
