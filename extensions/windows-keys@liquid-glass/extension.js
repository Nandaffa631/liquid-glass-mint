// Windows Keys (liquid-glass-project, Stage 31)
// Windows-style shortcuts that Cinnamon's keyboard settings cannot express on their own.
// The plain remaps (Win+Shift+S, Win+L, Win+Tab, Win+R, ...) are gsettings, see scripts/stage31-windows-keys.sh.
//
//   Super+Down        maximized/tiled window -> restore, otherwise minimize (Windows behaviour)
//   Super+M           minimize every normal window on this workspace
//   Super+Shift+M     bring back the windows Super+M minimized
//   Super+A           open/close the Control Center applet
//   Super+I           Settings
//   Ctrl+Shift+Esc    System Monitor (Task Manager)

const Main = imports.ui.main;
const Meta = imports.gi.Meta;
const Util = imports.misc.util;
const AppletManager = imports.ui.appletManager;

const PREFIX = 'windows-keys-lg-';
let minimizedByUs = [];

function normalWindows(ws) {
    return ws.list_windows().filter(w =>
        w.get_window_type() === Meta.WindowType.NORMAL && !w.is_skip_taskbar());
}

function smartDown() {
    const w = global.display.get_focus_window();
    if (!w || w.get_window_type() !== Meta.WindowType.NORMAL) return;
    if (w.get_maximized()) {
        w.unmaximize(Meta.MaximizeFlags.BOTH);  // also un-tiles a half-screen window
    } else if (w.can_minimize()) {
        w.minimize();
    }
}

function minimizeAll() {
    const ws = global.workspace_manager.get_active_workspace();
    minimizedByUs = normalWindows(ws).filter(w => !w.minimized && w.can_minimize());
    // Keep stacking order so restore brings them back in the same order.
    minimizedByUs = global.display.sort_windows_by_stacking(minimizedByUs);
    minimizedByUs.forEach(w => w.minimize());
}

function restoreAll() {
    const ws = global.workspace_manager.get_active_workspace();
    const alive = normalWindows(ws);
    const list = minimizedByUs.filter(w => alive.includes(w) && w.minimized);
    minimizedByUs = [];
    list.forEach(w => w.unminimize());
    if (list.length) list[list.length - 1].activate(global.get_current_time());
}

function toggleControlCenter() {
    const inst = AppletManager.getRunningInstancesForUuid('control-center@liquid-glass');
    if (inst && inst.length && inst[0].menu) inst[0].menu.toggle();
}

const KEYS = [
    ['smart-down',     '<Super>Down',            smartDown],
    ['minimize-all',   '<Super>m',               minimizeAll],
    ['restore-all',    '<Super><Shift>m',        restoreAll],
    ['control-center', '<Super>a',               toggleControlCenter],
    ['settings',       '<Super>i',               () => Util.spawn(['cinnamon-settings'])],
    ['task-manager',   '<Control><Shift>Escape', () => Util.spawn(['gnome-system-monitor', '-p'])],
];

function init(metadata) {}

function enable() {
    for (const [name, binding, cb] of KEYS)
        Main.keybindingManager.addHotKey(PREFIX + name, binding, cb);
}

function disable() {
    for (const [name] of KEYS)
        Main.keybindingManager.removeHotKey(PREFIX + name);
    minimizedByUs = [];
}
