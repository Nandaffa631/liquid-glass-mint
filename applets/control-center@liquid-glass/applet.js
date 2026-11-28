// Control Center (liquid-glass-project): a macOS-style panel of real quick controls.
//
// Every tile does what it says:
//   Wi-Fi           nmcli radio wifi on|off
//   Do Not Disturb  org.cinnamon.desktop.notifications display-notifications (inverted)
//   Night Light     org.cinnamon.settings-daemon.plugins.color night-light-enabled
//   Gaming Mode     ~/.local/bin/glass-profile gaming|daily
//   Microphone      wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
//   Appearance      ~/.local/bin/glass-appearance toggle (light / dark glass)
//   Screenshot      gnome-screenshot -i
//   Display, Wallpaper, Settings   cinnamon-settings [display|backgrounds]
//   StandBy         ~/.local/bin/glass-standby (full-screen clock)
//   Sleep           systemctl suspend (real sleep; a key press wakes the PC to the lock screen)
//   Sound           wpctl (PipeWire) volume + mute of the default output
// Uses only short-lived subprocesses and Gio.Settings (no long-lived service clients).
// Colours come from the Cinnamon theme (.lg-cc-* classes in LiquidGlass-Dark / LiquidGlass-Light),
// so the panel follows light and dark mode.
const Applet = imports.ui.applet;
const PopupMenu = imports.ui.popupMenu;
const St = imports.gi.St;
const Gio = imports.gi.Gio;
const GLib = imports.gi.GLib;
const Clutter = imports.gi.Clutter;
const Util = imports.misc.util;

const GLASS_PROFILE = GLib.get_home_dir() + '/.local/bin/glass-profile';
const GAMING_STATE = GLib.get_user_state_dir() + '/glass-profile/saved';
const GLASS_APPEARANCE = GLib.get_home_dir() + '/.local/bin/glass-appearance';
const GLASS_STANDBY = GLib.get_home_dir() + '/.local/bin/glass-standby';

function run(argv, cb) {
    try {
        Util.spawnCommandLineAsyncIO(null, (out, err, code) => { if (cb) cb(out || '', code); }, {argv: argv});
    } catch (e) {
        if (cb) cb('', -1);
    }
}

class Tile {
    // A toggle (or action) tile: round icon bubble + title + subtitle.
    constructor(iconName, title, onClick, wide = true) {
        this.active = false;
        this.actor = new St.Button({style_class: 'lg-cc-tile ' + (wide ? 'lg-cc-wide' : 'lg-cc-small'),
                                    reactive: true, can_focus: true, track_hover: true, x_expand: true});
        let box = new St.BoxLayout({vertical: !wide, style: 'spacing: ' + (wide ? 10 : 6) + 'px;'});
        // fixed 30x30 so the bubble is always a circle (in the small vertical tiles it was stretched)
        this.bubble = new St.Bin({style_class: 'lg-cc-bubble', x_expand: false, y_expand: false,
                                  x_align: Clutter.ActorAlign.CENTER, y_align: Clutter.ActorAlign.CENTER});
        this.bubble.set_size(30, 30);
        this.icon = new St.Icon({icon_name: iconName, icon_size: 16});
        this.bubble.set_child(this.icon);
        let labels = new St.BoxLayout({vertical: true, y_align: Clutter.ActorAlign.CENTER});
        this.title = new St.Label({text: title, style_class: 'lg-cc-title'});
        this.sub = new St.Label({text: '', style_class: 'lg-cc-sub'});
        labels.add_child(this.title);
        if (wide) labels.add_child(this.sub);
        if (!wide) {
            this.bubble.x_align = Clutter.ActorAlign.CENTER;
            this.title.x_align = Clutter.ActorAlign.CENTER;
        }
        box.add_child(this.bubble);
        box.add_child(labels);
        this.actor.set_child(box);
        this.wide = wide;
        this.actor.connect('clicked', () => onClick(this));
    }

    set(active, subtitle, iconName) {
        this.active = !!active;
        if (subtitle !== undefined) this.sub.text = subtitle;
        if (iconName) this.icon.icon_name = iconName;
        if (this.active) this.bubble.add_style_class_name('lg-cc-on');
        else this.bubble.remove_style_class_name('lg-cc-on');
    }
}

class ControlCenterApplet extends Applet.IconApplet {
    constructor(metadata, orientation, panelHeight, instanceId) {
        super(orientation, panelHeight, instanceId);
        // two-toggle glyph like the macOS Control Center (own drawing, ships with the applet)
        let glyph = metadata.path + '/control-center-symbolic.svg';
        if (GLib.file_test(glyph, GLib.FileTest.EXISTS)) this.set_applet_icon_symbolic_path(glyph);
        else this.set_applet_icon_symbolic_name('preferences-system-symbolic');
        this.set_applet_tooltip('Control Center');

        this.menuManager = new PopupMenu.PopupMenuManager(this);
        this.menu = new Applet.AppletPopupMenu(this, orientation);
        this.menuManager.addMenu(this.menu);

        this.notif = new Gio.Settings({schema_id: 'org.cinnamon.desktop.notifications'});
        this.color = new Gio.Settings({schema_id: 'org.cinnamon.settings-daemon.plugins.color'});
        this.theme = new Gio.Settings({schema_id: 'org.cinnamon.theme'});
        this._sigs = [
            [this.theme, this.theme.connect('changed::name', () => this._refreshAppearance())],
            [this.notif, this.notif.connect('changed::display-notifications', () => this._refreshSettings())],
            [this.color, this.color.connect('changed::night-light-enabled', () => this._refreshSettings())],
        ];
        this._volTimer = 0;
        this._pendingVol = null;

        this._build();
        this.menu.connect('open-state-changed', (m, open) => { if (open) this._refreshAll(); });
    }

    _build() {
        let root = new St.BoxLayout({vertical: true, style: 'padding: 6px 4px; spacing: 10px;'});

        // toggles: 2 x 2
        this.wifi = new Tile('network-wireless-symbolic', 'Wi-Fi', t => {
            run(['nmcli', 'radio', 'wifi', t.active ? 'off' : 'on'], () => this._refreshWifi());
            t.set(!t.active, t.active ? 'Turning off…' : 'Turning on…');
        });
        this.dnd = new Tile('notifications-disabled-symbolic', 'Do Not Disturb', t => {
            this.notif.set_boolean('display-notifications', t.active); // active (DND on) -> show again
        });
        this.night = new Tile('night-light-symbolic', 'Night Light', t => {
            this.color.set_boolean('night-light-enabled', !t.active);
        });
        this.gaming = new Tile('input-gaming-symbolic', 'Gaming Mode', t => {
            run([GLASS_PROFILE, t.active ? 'daily' : 'gaming'], () => this._refreshGaming());
            t.set(!t.active, '…');
        });
        this.mic = new Tile('audio-input-microphone-symbolic', 'Microphone', t => {
            run(['wpctl', 'set-mute', '@DEFAULT_AUDIO_SOURCE@', 'toggle'], () => this._refreshMic());
        });
        this.look = new Tile('weather-clear-night-symbolic', 'Appearance', t => {
            this.menu.close();
            // let the menu finish closing before the theme reloads
            GLib.timeout_add(GLib.PRIORITY_DEFAULT, 260, () => { run([GLASS_APPEARANCE, 'toggle']); return GLib.SOURCE_REMOVE; });
        });
        let standby = new Tile('preferences-system-time-symbolic', 'StandBy', () => {
            this.menu.close();
            GLib.timeout_add(GLib.PRIORITY_DEFAULT, 300, () => { Util.spawn([GLASS_STANDBY]); return GLib.SOURCE_REMOVE; });
        });
        standby.set(false, 'Clock');
        let sleep = new Tile('system-suspend-symbolic', 'Sleep', () => {
            this.menu.close();
            GLib.timeout_add(GLib.PRIORITY_DEFAULT, 400, () => { Util.spawn(['systemctl', 'suspend']); return GLib.SOURCE_REMOVE; });
        });
        sleep.set(false, 'Sleep now');
        for (let [a, b] of [[this.wifi, this.dnd], [this.night, this.gaming], [this.mic, this.look], [standby, sleep]]) {
            let row = new St.BoxLayout({style: 'spacing: 10px;'});
            row.add_child(a.actor); row.add_child(b.actor);
            root.add_child(row);
        }

        // actions
        let shot = new Tile('camera-photo-symbolic', 'Screenshot', () => {
            this.menu.close();
            GLib.timeout_add(GLib.PRIORITY_DEFAULT, 300, () => { Util.spawn(['gnome-screenshot', '-i']); return GLib.SOURCE_REMOVE; });
        }, false);
        let settings = new Tile('preferences-system-symbolic', 'Settings', () => {
            this.menu.close(); Util.spawn(['cinnamon-settings']);
        }, false);
        let display = new Tile('preferences-desktop-display-symbolic', 'Display', () => {
            this.menu.close(); Util.spawn(['cinnamon-settings', 'display']);
        }, false);
        let wallpaper = new Tile('preferences-desktop-wallpaper-symbolic', 'Wallpaper', () => {
            this.menu.close(); Util.spawn(['cinnamon-settings', 'backgrounds']);
        }, false);
        let row3 = new St.BoxLayout({style: 'spacing: 10px;'});
        for (let t of [shot, display, wallpaper, settings]) row3.add_child(t.actor);
        root.add_child(row3);

        // sound card
        let card = new St.BoxLayout({vertical: true, style_class: 'lg-cc-card'});
        let head = new St.BoxLayout({style: 'spacing: 8px;'});
        head.add_child(new St.Label({text: 'Sound', x_expand: true, style_class: 'lg-cc-title'}));
        this.volLabel = new St.Label({text: '', style_class: 'lg-cc-sub'});
        head.add_child(this.volLabel);
        card.add_child(head);
        let sliderRow = new St.BoxLayout({style: 'spacing: 4px;'});
        this.muteBtn = new St.Button({style_class: 'lg-cc-mute', y_align: Clutter.ActorAlign.CENTER});
        this.muteIcon = new St.Icon({icon_name: 'audio-volume-high-symbolic', icon_size: 16});
        this.muteBtn.set_child(this.muteIcon);
        this.muteBtn.connect('clicked', () => run(['wpctl', 'set-mute', '@DEFAULT_AUDIO_SINK@', 'toggle'], () => this._refreshVolume()));
        sliderRow.add_child(this.muteBtn);
        this.slider = new PopupMenu.PopupSliderMenuItem(0.5);
        this.slider.actor.x_expand = true;
        this.slider.connect('value-changed', (item, v) => this._setVolume(v));
        sliderRow.add_child(this.slider.actor);
        card.add_child(sliderRow);
        root.add_child(card);

        this.menu.addActor(root);
    }

    _setVolume(v) {
        this._pendingVol = Math.max(0, Math.min(1, v));
        this.volLabel.text = Math.round(this._pendingVol * 100) + '%';
        if (this._volTimer) return;
        // at most ~16 volume commands per second while dragging
        this._volTimer = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 60, () => {
            this._volTimer = 0;
            if (this._pendingVol !== null) {
                run(['wpctl', 'set-volume', '@DEFAULT_AUDIO_SINK@', this._pendingVol.toFixed(2)]);
                this._pendingVol = null;
            }
            return GLib.SOURCE_REMOVE;
        });
    }

    _refreshAll() {
        this._refreshWifi();
        this._refreshSettings();
        this._refreshGaming();
        this._refreshVolume();
        this._refreshMic();
        this._refreshAppearance();
    }

    _refreshMic() {
        run(['wpctl', 'get-volume', '@DEFAULT_AUDIO_SOURCE@'], (out) => {
            if (!/Volume:/.test(out)) { this.mic.set(false, 'No microphone', 'microphone-disabled-symbolic'); return; }
            let muted = out.includes('MUTED');
            this.mic.set(!muted, muted ? 'Muted' : 'On',
                         muted ? 'microphone-sensitivity-muted-symbolic' : 'audio-input-microphone-symbolic');
        });
    }

    _refreshAppearance() {
        let light = /Light/.test(this.theme.get_string('name'));
        this.look.set(!light, light ? 'Light' : 'Dark', light ? 'weather-clear-symbolic' : 'weather-clear-night-symbolic');
    }

    _refreshWifi() {
        run(['nmcli', '-t', '-f', 'WIFI', 'radio'], (out) => {
            let on = out.trim() === 'enabled';
            if (!on) { this.wifi.set(false, 'Off'); return; }
            run(['nmcli', '-t', '-f', 'ACTIVE,SSID', 'device', 'wifi', 'list', '--rescan', 'no'], (list) => {
                let line = list.split('\n').find(l => l.startsWith('yes:'));
                this.wifi.set(true, line ? line.slice(4).replace(/\\:/g, ':') : 'On, not connected');
            });
        });
    }

    _refreshSettings() {
        let dndOn = !this.notif.get_boolean('display-notifications');
        this.dnd.set(dndOn, dndOn ? 'On' : 'Off');
        let nightOn = this.color.get_boolean('night-light-enabled');
        this.night.set(nightOn, nightOn ? 'On' : 'Off');
    }

    _refreshGaming() {
        let on = GLib.file_test(GAMING_STATE, GLib.FileTest.EXISTS);
        this.gaming.set(on, on ? 'On (effects off)' : 'Off');
    }

    _refreshVolume() {
        run(['wpctl', 'get-volume', '@DEFAULT_AUDIO_SINK@'], (out) => {
            let m = out.match(/Volume:\s*([0-9.]+)/);
            if (!m) { this.volLabel.text = 'no output device'; return; }
            let v = Math.min(1, parseFloat(m[1]));
            let muted = out.includes('MUTED');
            this.slider.setValue(v);
            this.volLabel.text = muted ? 'Muted' : Math.round(v * 100) + '%';
            this.muteIcon.icon_name = muted ? 'audio-volume-muted-symbolic' : 'audio-volume-high-symbolic';
        });
    }

    on_applet_clicked() {
        this.menu.toggle();
    }

    on_applet_removed_from_panel() {
        if (this._volTimer) { GLib.source_remove(this._volTimer); this._volTimer = 0; }
        for (let [obj, id] of this._sigs) { try { obj.disconnect(id); } catch (e) {} }
        this._sigs = [];
        this.menu.destroy();
    }
}

function main(metadata, orientation, panelHeight, instanceId) {
    return new ControlCenterApplet(metadata, orientation, panelHeight, instanceId);
}
