// Glass Widgets (liquid-glass-project): light desktop widgets in the Liquid Glass style.
// One desklet, several instances; each instance is one widget kind (right-click -> Configure):
//   clock     time and date (updates once a minute through Cinnamon's wall clock)
//   calendar  this month, today marked (redrawn when the date changes)
//   system    CPU %, RAM used, GPU and CPU temperature (reads /proc and /sys every 3 s)
//   music     now playing from any MPRIS player, with previous / play-pause / next (D-Bus, every 3 s)
//   localsend drop files on it (or click it) to send them with LocalSend. Cinnamon does not hand dropped
//             files to desklets, so the card writes where it is on screen to ~/.cache/glass-widgets/localsend.json
//             and the helper glass-localsend-drop puts a drop target exactly over it while a drag is going on.
// Runs inside the Cinnamon process: no extra program, no web engine. Colours come from the theme
// (.lg-widget* classes in LiquidGlass-Dark / LiquidGlass-Light), so it follows light and dark mode.
const Desklet = imports.ui.desklet;
const Settings = imports.ui.settings;
const St = imports.gi.St;
const Gio = imports.gi.Gio;
const GLib = imports.gi.GLib;
const Clutter = imports.gi.Clutter;
const CinnamonDesktop = imports.gi.CinnamonDesktop;
const Util = imports.misc.util;

const EDITOR = GLib.get_home_dir() + '/.local/bin/glass-widgets-editor';
const LS_HELPER = GLib.get_home_dir() + '/.local/bin/glass-localsend-drop';
const LS_RECTS = GLib.get_user_cache_dir() + '/glass-widgets/localsend.json';

const decoder = new TextDecoder();

function readText(path) {
    try {
        let [ok, bytes] = GLib.file_get_contents(path);
        return ok ? decoder.decode(bytes) : null;
    } catch (e) {
        return null;
    }
}

function findHwmon(name) {
    // /sys/class/hwmon/hwmonN/name == name  ->  that directory
    for (let i = 0; i < 16; i++) {
        let dir = '/sys/class/hwmon/hwmon' + i;
        let n = readText(dir + '/name');
        if (n === null) continue;
        if (n.trim() === name) return dir;
    }
    return null;
}

class GlassWidgets extends Desklet.Desklet {
    constructor(metadata, deskletId) {
        super(metadata, deskletId);
        this.kind = 'clock';
        this.timers = [];
        this.sigs = [];
        this.settings = new Settings.DeskletSettings(this, metadata.uuid, deskletId);
        this.settings.bind('kind', 'kind', () => this.build());
        // positions are edited in the Widgets app, not by dragging on the desktop
        if (this._draggable) this._draggable.inhibit = true;
        this._menu.addAction('Edit widgets…', () => Util.spawn([EDITOR]));
        this.build();
    }

    // ---- lifecycle ----
    clearTimers() {
        for (let id of this.timers) GLib.source_remove(id);
        this.timers = [];
        for (let [obj, id] of this.sigs) { try { obj.disconnect(id); } catch (e) {} }
        this.sigs = [];
    }

    every(ms, fn) {
        fn();
        this.timers.push(GLib.timeout_add(GLib.PRIORITY_LOW, ms, () => { fn(); return GLib.SOURCE_CONTINUE; }));
    }

    on_desklet_removed() {
        this.clearTimers();
        this.writeRect(null);
    }

    build() {
        this.clearTimers();
        let box = new St.BoxLayout({vertical: true, style_class: 'lg-widget lg-widget-' + this.kind});
        this.box = box;
        if (this.kind === 'calendar') this.buildCalendar(box);
        else if (this.kind === 'system') this.buildSystem(box);
        else if (this.kind === 'music') this.buildMusic(box);
        else if (this.kind === 'localsend') this.buildLocalSend(box);
        else this.buildClock(box);
        if (this.kind !== 'localsend') this.writeRect(null);
        this.setContent(box);
    }

    label(text, cls, parent) {
        let l = new St.Label({text: text || '', style_class: cls});
        if (parent) parent.add_child(l);
        return l;
    }

    // ---- LocalSend ----
    buildLocalSend(box) {
        let btn = new St.Button({reactive: true, track_hover: true, x_expand: true, style: 'padding: 0;'});
        let row = new St.BoxLayout({style: 'spacing: 14px;'});
        row.add_child(new St.Icon({icon_name: 'org.localsend.localsend_app', icon_type: St.IconType.FULLCOLOR,
                                   icon_size: 44, y_align: Clutter.ActorAlign.CENTER}));
        let text = new St.BoxLayout({vertical: true, y_align: Clutter.ActorAlign.CENTER, x_expand: true});
        this.label('LOCALSEND', 'lg-widget-title', text);
        this.label('Drop files to send', 'lg-widget-value', text).style = 'font-size: 11pt; padding-top: 1px;';
        this.label('or click to choose', 'lg-widget-sub', text);
        row.add_child(text);
        btn.set_child(row);
        btn.connect('clicked', () => Util.spawn([LS_HELPER, '--choose']));
        box.add_child(btn);
        // tell the drop helper where this card is (also after it moves)
        let write = () => {
            if (this.kind !== 'localsend' || !this.box) return;
            let [x, y] = this.box.get_transformed_position();
            let [w, h] = this.box.get_transformed_size();
            if (w > 1 && h > 1) this.writeRect([Math.round(x), Math.round(y), Math.round(w), Math.round(h)]);
        };
        this.sigs.push([this.actor, this.actor.connect('notify::allocation', write)]);
        this.sigs.push([box, box.connect('notify::allocation', write)]);
        // and a cheap re-check (nothing is written unless the rect changed): covers moves without a relayout
        this.timers.push(GLib.timeout_add(GLib.PRIORITY_LOW, 3000, () => { write(); return GLib.SOURCE_CONTINUE; }));
    }

    // rects of every LocalSend card, keyed by desklet id; null removes this one
    writeRect(rect) {
        let sig = rect ? rect.join(',') : '';
        if (sig === this._lsRect) return;
        this._lsRect = sig;
        let all = {};
        try { all = JSON.parse(readText(LS_RECTS) || '{}'); } catch (e) {}
        let key = String(this.instance_id);
        if (rect === null || this.kind !== 'localsend') delete all[key];
        else all[key] = {x: rect[0], y: rect[1], w: rect[2], h: rect[3], radius: 22};
        try {
            GLib.mkdir_with_parents(GLib.path_get_dirname(LS_RECTS), 0o755);
            GLib.file_set_contents(LS_RECTS, JSON.stringify(all));
        } catch (e) {}
    }

    // ---- clock ----
    buildClock(box) {
        this.date = this.label('', 'lg-widget-date', box);
        this.time = this.label('', 'lg-widget-time', box);
        this.wall = new CinnamonDesktop.WallClock();
        let update = () => {
            let now = GLib.DateTime.new_now_local();
            let fmt = this.wall.get_default_time_format().replace('%l', '%-l').replace(':%S', '');
            this.time.text = now.format(fmt).trim();
            this.date.text = now.format('%A, %-d %B').toUpperCase();
        };
        this.sigs.push([this.wall, this.wall.connect('notify::clock', update)]);
        update();
    }

    // ---- calendar ----
    buildCalendar(box) {
        let head = new St.BoxLayout({style_class: 'lg-widget-head'});
        this.month = this.label('', 'lg-widget-month', head);
        this.month.x_expand = true;
        this.month.clutter_text.ellipsize = 0;   // never "NOVEMB..."
        this.year = this.label('', 'lg-widget-sub', head);
        box.add_child(head);
        this.grid = new St.BoxLayout({vertical: true, style_class: 'lg-widget-grid'});
        box.add_child(this.grid);
        this.calDay = -1;
        this.wall = new CinnamonDesktop.WallClock();
        let update = () => this.drawCalendar();
        this.sigs.push([this.wall, this.wall.connect('notify::clock', update)]);
        update();
    }

    drawCalendar() {
        let now = GLib.DateTime.new_now_local();
        if (now.get_day_of_month() === this.calDay) return;
        this.calDay = now.get_day_of_month();
        this.month.text = now.format('%B').toUpperCase();
        this.year.text = now.format('%Y');
        this.grid.destroy_all_children();
        let row = new St.BoxLayout();
        for (let i = 0; i < 7; i++) {   // weekday initials, Sunday first
            let d = GLib.DateTime.new_local(2023, 1, 1 + i, 0, 0, 0);
            this.label(d.format('%a').substring(0, 1), 'lg-widget-cell lg-widget-wd', row);
        }
        this.grid.add_child(row);
        let first = GLib.DateTime.new_local(now.get_year(), now.get_month(), 1, 0, 0, 0);
        let lead = first.get_day_of_week() % 7;       // 1 = Monday ... 7 = Sunday -> 0 = Sunday
        let start = first.add_days(-lead);
        let daysInMonth = first.add_months(1).add_days(-1).get_day_of_month();
        let weeks = Math.ceil((lead + daysInMonth) / 7);
        for (let w = 0; w < weeks; w++) {
            row = new St.BoxLayout();
            for (let i = 0; i < 7; i++) {
                let c = start.add_days(w * 7 + i);
                let cls = 'lg-widget-cell';
                if (c.get_month() !== now.get_month()) cls += ' lg-widget-dim';
                else if (c.get_day_of_month() === now.get_day_of_month()) cls += ' lg-widget-today';
                this.label(String(c.get_day_of_month()), cls, row);
            }
            this.grid.add_child(row);
        }
    }

    // ---- system ----
    bar(parent, name) {
        let line = new St.BoxLayout({vertical: true, style_class: 'lg-widget-line'});
        let top = new St.BoxLayout();
        this.label(name, 'lg-widget-sub', top);
        top.add_child(new St.Widget({x_expand: true}));
        let value = this.label('–', 'lg-widget-value', top);
        line.add_child(top);
        let track = new St.BoxLayout({style_class: 'lg-widget-track', x_expand: true});   // fill grows from the left
        let fill = new St.Widget({style_class: 'lg-widget-fill lg-widget-fill-' + name.toLowerCase().replace(/[^a-z]/g, ''),
                                  x_align: Clutter.ActorAlign.START, x_expand: false});
        track.add_child(fill);
        line.add_child(track);
        parent.add_child(line);
        return {value, fill, track};
    }

    setBar(b, fraction, text) {
        b.value.text = text;
        let w = b.track.width || 230;
        b.fill.width = Math.max(4, Math.round(w * Math.max(0, Math.min(1, fraction))));
    }

    buildSystem(box) {
        this.label('SYSTEM', 'lg-widget-title', box);
        this.bCpu = this.bar(box, 'CPU');
        this.bRam = this.bar(box, 'RAM');
        this.bGpu = this.bar(box, 'GPU °C');
        this.bTemp = this.bar(box, 'CPU °C');
        this.bDisk = this.bar(box, 'DISK');
        this.diskTick = 0;
        this.gpuMon = findHwmon('amdgpu');
        this.cpuMon = findHwmon('k10temp');
        this.cpuPrev = null;
        this.every(3000, () => this.updateSystem());
    }

    updateSystem() {
        let stat = readText('/proc/stat');
        if (stat) {
            let v = stat.split('\n')[0].trim().split(/\s+/).slice(1).map(Number);
            let idle = v[3] + v[4], total = v.reduce((a, b) => a + b, 0);
            if (this.cpuPrev && total > this.cpuPrev[1]) {
                let use = 1 - (idle - this.cpuPrev[0]) / (total - this.cpuPrev[1]);
                this.setBar(this.bCpu, use, Math.round(use * 100) + '%');
            }
            this.cpuPrev = [idle, total];
        }
        let mem = readText('/proc/meminfo');
        if (mem) {
            let get = k => Number((mem.match(new RegExp('^' + k + ':\\s+(\\d+)', 'm')) || [0, 0])[1]);
            let total = get('MemTotal'), avail = get('MemAvailable');
            if (total) this.setBar(this.bRam, (total - avail) / total, ((total - avail) / 1048576).toFixed(1) + ' / ' + Math.round(total / 1048576) + ' GB');
        }
        let temp = (mon, b) => {
            let t = mon ? readText(mon + '/temp1_input') : null;
            if (t !== null) { let c = Number(t) / 1000; this.setBar(b, c / 100, Math.round(c) + '°'); }
        };
        temp(this.gpuMon, this.bGpu);
        temp(this.cpuMon, this.bTemp);
        if (this.diskTick++ % 20 === 0) {   // disk space changes slowly: once a minute
            try {
                let info = Gio.File.new_for_path('/').query_filesystem_info('filesystem::size,filesystem::free', null);
                let size = info.get_attribute_uint64('filesystem::size'), free = info.get_attribute_uint64('filesystem::free');
                if (size) this.setBar(this.bDisk, (size - free) / size, Math.round(free / 1e9) + ' GB free');
            } catch (e) {}
        }
    }

    // ---- now playing ----
    buildMusic(box) {
        let row = new St.BoxLayout({style_class: 'lg-widget-musicrow'});
        this.art = new St.Bin({style_class: 'lg-widget-art',
                               child: new St.Icon({icon_name: 'audio-x-generic-symbolic', icon_size: 26, style: 'icon-size: 26px;'})});
        row.add_child(this.art);
        let meta = new St.BoxLayout({vertical: true, x_expand: true, y_align: Clutter.ActorAlign.CENTER});
        this.label('NOW PLAYING', 'lg-widget-title', meta);
        this.title = this.label('Nothing playing', 'lg-widget-songtitle', meta);
        this.artist = this.label('', 'lg-widget-sub', meta);
        this.title.clutter_text.ellipsize = 3;   // Pango.EllipsizeMode.END
        this.artist.clutter_text.ellipsize = 3;
        row.add_child(meta);
        box.add_child(row);
        let ctl = new St.BoxLayout({style_class: 'lg-widget-controls', x_align: Clutter.ActorAlign.CENTER});
        let mk = (icon, method) => {
            let b = new St.Button({style_class: 'lg-widget-btn',
                                   child: new St.Icon({icon_name: icon, icon_size: 20, style: 'icon-size: 20px;'})});
            b.connect('clicked', () => this.player && this.callPlayer(method));
            ctl.add_child(b);
            return b;
        };
        mk('media-skip-backward-symbolic', 'Previous');
        this.playBtn = mk('media-playback-start-symbolic', 'PlayPause');
        mk('media-skip-forward-symbolic', 'Next');
        box.add_child(ctl);
        this.player = null;
        this.every(3000, () => this.updateMusic());
    }

    dbus(dest, path, iface, method, params, cb) {
        Gio.DBus.session.call(dest, path, iface, method, params, null, Gio.DBusCallFlags.NONE, 800, null, (conn, res) => {
            try { cb(conn.call_finish(res).deep_unpack()); } catch (e) { cb(null); }
        });
    }

    callPlayer(method) {
        this.dbus(this.player, '/org/mpris/MediaPlayer2', 'org.mpris.MediaPlayer2.Player', method, null, () => {
            GLib.timeout_add(GLib.PRIORITY_LOW, 300, () => { this.updateMusic(); return GLib.SOURCE_REMOVE; });
        });
    }

    updateMusic() {
        this.dbus('org.freedesktop.DBus', '/org/freedesktop/DBus', 'org.freedesktop.DBus', 'ListNames', null, r => {
            let names = r ? r[0].filter(n => n.startsWith('org.mpris.MediaPlayer2.')) : [];
            if (!names.length) { this.showTrack(null); return; }
            let results = [], left = names.length;
            for (let n of names) {
                this.dbus(n, '/org/mpris/MediaPlayer2', 'org.freedesktop.DBus.Properties', 'GetAll',
                          new GLib.Variant('(s)', ['org.mpris.MediaPlayer2.Player']), props => {
                    if (props) results.push([n, props[0]]);
                    if (--left === 0) this.pickTrack(results);
                });
            }
        });
    }

    pickTrack(results) {
        let unpack = v => (v && v.deep_unpack) ? v.deep_unpack() : v;
        let best = null;
        for (let [name, p] of results) {
            let status = unpack(p.PlaybackStatus);
            if (status === 'Stopped' || !p.Metadata) continue;
            let md = unpack(p.Metadata);
            let item = {name, status,
                        title: unpack(md['xesam:title']) || '',
                        artist: (unpack(md['xesam:artist']) || []).map(unpack).join(', '),
                        art: unpack(md['mpris:artUrl']) || ''};
            if (!best || (status === 'Playing' && best.status !== 'Playing')) best = item;
        }
        this.showTrack(best);
    }

    showTrack(t) {
        this.player = t ? t.name : null;
        this.title.text = t && t.title ? t.title : 'Nothing playing';
        this.artist.text = t ? t.artist : '';
        this.playBtn.child.icon_name = t && t.status === 'Playing' ? 'media-playback-pause-symbolic' : 'media-playback-start-symbolic';
        if (t && t.art && t.art.startsWith('file://')) {
            this.art.style = 'background-image: url("' + t.art.replace(/"/g, '') + '"); background-size: cover;';
            this.art.child.visible = false;
        } else {
            this.art.style = null;
            this.art.child.visible = true;
        }
    }
}

function main(metadata, deskletId) {
    return new GlassWidgets(metadata, deskletId);
}
