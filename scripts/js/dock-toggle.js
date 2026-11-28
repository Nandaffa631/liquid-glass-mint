// Calls the dock extension's own toggleAutoHide() (what it runs 100 ms after enable), to test whether the
// auto-hide loop starts when asked.
(function () {
    const FU = imports.misc.fileUtils;
    let mod = FU.getModuleByIndex(imports.ui.extension.getExtension('centered-cinnamon-dock@mostlynick3').moduleIndex);
    try { mod.toggleAutoHide(); return 'toggleAutoHide ran'; } catch (e) { return 'ERR ' + e + ' ' + e.stack; }
})();
