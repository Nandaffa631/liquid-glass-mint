// Read-only calls into the dock extension's own functions (live closures) to see why auto-hide is off.
(function () {
    const FU = imports.misc.fileUtils;
    let ext = imports.ui.extension.getExtension('centered-cinnamon-dock@mostlynick3');
    let mod = FU.getModuleByIndex(ext.moduleIndex);
    let p = Main.panelManager.panels.find(q => q && q.panelPosition == 1);
    let out = [];
    let call = (name, ...a) => { try { return JSON.stringify(mod[name](...a)); } catch (e) { return 'ERR ' + e; } };
    out.push('shouldApplyToPanel=' + call('shouldApplyToPanel', p));
    out.push('getPanelIdentifier=' + call('getPanelIdentifier', p));
    out.push('getPanelLocation=' + call('getPanelLocation', p));
    out.push('autoHide=' + call('getPanelSetting', p, 'autoHide') + ' hideOnFullscreen=' + call('getPanelSetting', p, 'hideOnFullscreen') + ' hideDelay=' + call('getPanelSetting', p, 'hideDelay'));
    out.push('isMouseOverDockOrMenus=' + call('isMouseOverDockOrMenus', p) + ' hasActiveMenus=' + call('hasActiveMenus', p));
    let [x, y] = global.get_pointer();
    out.push('isMouseInTriggerZone=' + call('isMouseInTriggerZone', p, x, y));
    out.push('panel.panelId=' + p.panelId + ' monitorIndex=' + p.monitorIndex);
    return out.join(' || ');
})();
