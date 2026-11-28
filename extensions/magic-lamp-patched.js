/*
 * extension.js
 * Copyright (C) 2024 Kevin Langman <klangman@gmail.com>
 *
 * This is a Cinnamon port of the Gnome Compiz-alike-magic-lamp-effect:
 * Copyright (C) 2020 Mauro Pepe <https://github.com/hermes83/compiz-alike-magic-lamp-effect>
 *
 * CinnamonMagicLamp is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by the
 * Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * CinnamonMagicLamp is distributed in the hope that it will be useful, but
 * WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.
 * See the GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along
 * with this program.  If not, see <http://www.gnu.org/licenses/>.
*/
const St = imports.gi.St;
const Clutter = imports.gi.Clutter;
const GObject = imports.gi.GObject;
const Meta = imports.gi.Meta;
const WindowUtils = imports.misc.windowUtils;


const Settings = imports.ui.settings;
const SignalManager = imports.misc.signalManager;
const Main = imports.ui.main;
const Mainloop = imports.mainloop;
const Lang = imports.lang;
const GLib = imports.gi.GLib;
const Util = imports.misc.util;
const Gettext = imports.gettext;
const MessageTray = imports.ui.messageTray;
const Panel = imports.ui.panel;

const ShouldAnimateManager = require("ShouldAnimateManager.js");

const MINIMIZE_EFFECT_NAME = "minimize-magic-lamp-effect";
const UNMINIMIZE_EFFECT_NAME = "unminimize-magic-lamp-effect";

const UUID = "CinnamonMagicLamp@klangman";

// ---- liquid-glass patch: macOS-like genie into the dock icon ----
// Stage 32: the jelly jiggle of Stage 30c is switched off (0) because the motion brief asks for no bounce or elastic
// deformation; the code stays so it can be turned back on. Easing is a symmetric cubic-bezier, so a restore is the
// exact time-reverse of a minimize (same path, same speed profile). The window fades over the last 45 % of a
// minimize and the first 45 % of a restore, so it never vanishes or pops in at the icon.
const LG_SETTLE      = 0;     // jelly settle after a restore lands, share of the genie duration (Stage 30c: 0.83)
const LG_JIGGLE      = 0;     // jiggle amplitude, fraction of the window size (Stage 30c: 0.05)
const LG_GRAB_PART   = 0.28;  // share of the minimize spent on the "grabbed" jiggle
const LG_NARROW      = 0.62;  // the window ends this wide relative to the dock icon
const LG_FADE        = 0.45;  // share of the motion (at the icon end) over which the window fades
function lgBezier(x1, y1, x2, y2) {
   const cx = 3 * x1, bx = 3 * (x2 - x1) - cx, ax = 1 - cx - bx;
   const cy = 3 * y1, by = 3 * (y2 - y1) - cy, ay = 1 - cy - by;
   const X = t => ((ax * t + bx) * t + cx) * t, Y = t => ((ay * t + by) * t + cy) * t;
   const dX = t => (3 * ax * t + 2 * bx) * t + cx;
   return x => {
      if (x <= 0) return 0;
      if (x >= 1) return 1;
      let t = x;
      for (let i = 0; i < 6; i++) { let e = X(t) - x, d = dX(t); if (Math.abs(e) < 1e-5 || Math.abs(d) < 1e-6) break; t -= e / d; }
      return Y(Math.min(1, Math.max(0, t)));
   };
}
const lgEase = lgBezier(0.42, 0.0, 0.58, 1.0);                      // symmetric: restore = minimize reversed
function lgSmooth(q) { return q <= 0 ? 0 : q >= 1 ? 1 : q * q * (3 - 2 * q); }
// Where the window's button sits in a bottom grouped window list (the dock), in screen coordinates, measured
// without transforms so it is right even while the dock is hidden or still rising. null when not found.
function lgDockButtonRect(metaWindow) {
   try {
      const AppletManager = imports.ui.appletManager;
      let apps = AppletManager.getRunningInstancesForUuid('grouped-window-list@cinnamon.org') || [];
      for (let a of apps) {
         if (!a.panel || a.panel.panelPosition != Panel.PanelLoc.bottom || !a.panel.actor) continue;
         for (let ws of (a.workspaces || [])) {
            for (let g of (ws.appGroups || [])) {
               if (!g || !g.actor || !g.groupState || !g.groupState.metaWindows) continue;
               if (!g.groupState.metaWindows.includes(metaWindow)) continue;
               let x = 0;
               for (let p = g.actor; p && p !== a.panel.actor; p = p.get_parent()) x += p.x;
               x += a.panel.actor.x;
               let m = a.panel.monitor;
               let h = a.panel.actor.height;
               if (!m || g.actor.width <= 0) return null;
               return {x: x, y: m.y + m.height - h, width: g.actor.width, height: h};
            }
         }
      }
   } catch (e) {}
   return null;
}
// Height of the bottom panel (our dock) on a monitor, 0 when there is none.
function lgBottomDockHeight(monitorIndex) {
   try {
      let panels = Main.panelManager.getPanelsInMonitor(monitorIndex);
      for (let p of panels)
         if (p.panelPosition == Panel.PanelLoc.bottom && p.actor) return p.actor.height;
   } catch (e) {}
   return 0;
}

const EffectType = {
   Default: 0,
   Sine: 1,
   Random: 2,
   DefaultSine: 3,
   SineDefault: 4
}

Gettext.bindtextdomain(UUID, GLib.get_home_dir() + "/.local/share/locale");

function _(text) {
  let locText = Gettext.dgettext(UUID, text);
  if (locText == text) {
    locText = window._(text);
  }
  return locText;
}

class CinnamonMagicLamp {
   constructor(metaData){
      this.meta = metaData;
      this.stack = [];
   }

   enable() {
      this.settings = new Settings.ExtensionSettings(this, UUID);

      // Register to intercept _shouldAnimate events
      this.shouldAnimateManager = new ShouldAnimateManager.ShouldAnimateManager( UUID );
      let error = this.shouldAnimateManager.connect(ShouldAnimateManager.Events.Minimize+ShouldAnimateManager.Events.Unminimize,
         function(actor, types, event) {
            // Override the cinnamon settings so Cinnamon will not attempt to animate the minimize/unminimize events
            return false;
         } );

      if (error) {
         let source = new MessageTray.Source(this.meta.name);
         let notification = new MessageTray.Notification(source, _("ERROR") + ": " + this.meta.name + " " + _("was NOT enabled"),
            _("The existing extension") + " " + error + " " + _("conflicts with this extension."),
            {icon: new St.Icon({icon_name: "cinnamon-magic-lamp", icon_type: St.IconType.FULLCOLOR, icon_size: source.ICON_SIZE })}
            );
         Main.messageTray.add(source);
         source.notify(notification);
      } else {
         this.signalManager = new SignalManager.SignalManager(null);
         this.signalManager.connect(global.window_manager, "minimize", this._minimize, this);
         this.signalManager.connect(global.window_manager, "unminimize", this._unminimize, this);
      }
   }

   disable() {
      // Disconnect for _shouldAnimate events
      this.shouldAnimateManager.disconnect();
      this.signalManager.disconnectAllSignals();
      global.get_window_actors().forEach((actor) => { this.destroyActorEffect(actor); });
   }

   _minimize(e, actor) {
      if (Main.overview.visible) {
         //Main.wm._shellwm.original_completed_minimize(actor);
         return;
      }
      let icon = this.getIcon(actor);

      // Create a window clone:
      // Since there already exists a global.window_manager-"minimize" handler in cinnamon which completes the minimize
      // we don't really have a showing window to animate. To get around this problem, we create a clone of the already
      // minimized window and put it in the place were the window had existed, then we apply the effect to the clone.
      // This works 99% of the time as long as a clone can be created, but some windows (like steam) don't seem to be
      // amenable to being cloned and we end up with an animation of a black window on minimize
      let metaWindowActor = actor.get_meta_window().get_compositor_private();
      let windowClone = WindowUtils.getCloneOrContent(metaWindowActor);
      let [x, y] = metaWindowActor.get_position();
      let [width, height] = metaWindowActor.get_size();
      windowClone.set_position(x, y);
      windowClone.set_size(width, height);
      global.overlay_group.add_child(windowClone);
      global.overlay_group.set_child_above_sibling(windowClone, null);

      this.destroyActorEffect(actor);
      metaWindowActor.add_effect_with_name(MINIMIZE_EFFECT_NAME, new MagicLampMinimizeEffect(this.settings, icon, windowClone));
   }

   _unminimize(e, actor) {
      actor.show();

      if (Main.overview.visible) {
         //Main.wm._shellwm.original_completed_unminimize(actor);
         return;
      }

      let icon = this.getIcon(actor);
      this.destroyActorEffect(actor);
      actor.add_effect_with_name(UNMINIMIZE_EFFECT_NAME, new MagicLampUnminimizeEffect(this.settings, icon));
   }

   getIcon(actor) {
      // liquid-glass patch: ask the dock's window list where this window's button is. While the dock is hidden it
      // is scaled to nothing, and the icon geometry it reports is a zero-size point (e.g. 379,712,0,0), which made
      // the genie fly to the top of the screen on restore.
      let lgRect = lgDockButtonRect(actor.meta_window);
      if (lgRect) {
         return lgRect;
      }
      let [success, icon] = actor.meta_window.get_icon_geometry();
      if (success && icon.width > 0 && icon.height > 0) {
         return icon;
      }

      let monitor = actor.meta_window.get_monitor();
      let panels = Main.panelManager.getPanelsInMonitor(monitor);
      let loc = -1;
      icon = {x: monitor.x + monitor.width / 2, y: monitor.y + monitor.height, width: 0, height: 0};
      // Find a panel and set the icon location to be the middle of the panel.
      // If more than one panel exists, use the below probability order to select
      // the most likely window-list location based on typical usage.
      // Window list location probability order: Bottom, Top, Left, Right
      for (let i = 0; i < panels.length; i++) {
         if (panels[i].panelPosition == Panel.PanelLoc.top) {
            loc = Panel.PanelLoc.top;
            icon.x = panels[i].monitor.x + panels[i].monitor.width / 2;
            icon.y = panels[i].monitor.y;
         } else if (loc != Panel.PanelLoc.top && loc != Panel.PanelLoc.left && panels[i].panelPosition == Panel.PanelLoc.right) {
            loc = Panel.PanelLoc.right;
            icon.x = panels[i].monitor.x + panels[i].monitor.width;
            icon.y = panels[i].monitor.y + panels[i].monitor.height / 2;
         } else if (loc != Panel.PanelLoc.top && panels[i].panelPosition == Panel.PanelLoc.left) {
            loc = Panel.PanelLoc.left;
            icon.x = panels[i].monitor.x;
            icon.y = panels[i].monitor.y + panels[i].monitor.height / 2;
         } else if (panels[i].panelPosition == Panel.PanelLoc.bottom) {
            loc = Panel.PanelLoc.bottom;
            icon.x = panels[i].monitor.x + panels[i].monitor.width / 2;
            icon.y = panels[i].monitor.y + panels[i].monitor.height;
            break;
         }
      }
      return icon;
   }

   destroyActorEffect(actor) {
      if (!actor) {
         return;
      }

      let minimizeEffect = actor.get_effect(MINIMIZE_EFFECT_NAME);
      if (minimizeEffect) {
         minimizeEffect.destroy();
      }

      let unminimizeEffect = actor.get_effect(UNMINIMIZE_EFFECT_NAME);
      if (unminimizeEffect) {
        unminimizeEffect.destroy();
      }
   }
}

var AbstractCommonMagicLampEffect = GObject.registerClass( {GTypeName : `Cjs_AbstractCommonMagicLampEffect_${Math.floor(Math.random() * 100000) + 1}`},

class AbstractCommonMagicLampEffect extends Clutter.DeformEffect {

   _init(settingsData, icon) {
      super._init();

      this.settings = settingsData;

      this.EPSILON = 40;

      this.isMinimizeEffect = false;
      this.newFrameEvent = null;
      this.completedEvent = null;

      this.timerId = null;
      this.msecs = 0;

      this.monitor = {x: 0, y: 0, width: 0, height: 0};
      this.iconMonitor = {x: 0, y: 0, width: 0, height: 0};
      this.window = {x: 0, y: 0, width: 0, height: 0, scale: 1};
      this.icon = icon;

      this.progress = 0;
      // liquid-glass patch: longer bend phase, closer to the macOS genie (was 0.3)
      this.split = 0.42;
      this.k = 0;
      this.j = 0;
      this.expandWidth = 0;
      this.fullWidth = 0;
      this.expandHeight = 0;
      this.fullHeight = 0;
      this.width = 0;
      this.height = 0;
      this.x = 0;
      this.y = 0;
      this.offsetX = 0;
      this.offsetY = 0;
      this.effectX = 0;
      this.effectY = 0;
      this.iconPosition = null;

      this.toTheBorder = true;   // true
      this.maxIconSize = null;    // 48
      this.alignIcon = 'center';  // 'left-top'

      this.EFFECT = this.settings.getValue("effect"); //'default' - 'sine'
      if (this.EFFECT === EffectType.Random) {
         this.EFFECT = Math.floor(Math.random() * 2);
      } else if (this.EFFECT === EffectType.DefaultSine) {
         if (this instanceof MagicLampMinimizeEffect) {
            this.EFFECT = EffectType.Default;
         } else {
            this.EFFECT = EffectType.Sine;
         }
      } else if (this.EFFECT === EffectType.SineDefault) {
         if (this instanceof MagicLampMinimizeEffect) {
            this.EFFECT = EffectType.Sine;
         } else {
            this.EFFECT = EffectType.Default;
         }
      }
      this.DURATION = this.settings.getValue("duration");
      this.X_TILES = this.settings.getValue("x-tiles");
      this.Y_TILES = this.settings.getValue("y-tiles");

      this.initialized = false;
   }

   destroy_actor(actor) {}

   on_tick_elapsed(timer, msecs) {}

   vfunc_set_actor(actor) {
      super.vfunc_set_actor(actor);

      if (!this.actor || this.initialized) {
         return;
      }

      this.initialized = true;

      this.monitor = Main.layoutManager.monitors[actor.meta_window.get_monitor()];

      [this.window.x, this.window.y] = [this.actor.get_x() - this.monitor.x, this.actor.get_y() - this.monitor.y];
      [this.window.width, this.window.height] = actor.get_size();

      if (!this.icon || (this.icon.x == 0 && this.icon.y == 0 && this.icon.width == 0 && this.icon.height == 0)) {
         this.icon.x = this.monitor.x + this.monitor.width / 2;
         this.icon.y = this.monitor.height + this.monitor.y;
      }

      Main.layoutManager.monitors.forEach((monitor, monitorIndex)  => {
         let scale = 1;
         if (global.display && global.display.get_monitor_scale) {
            scale = global.display.get_monitor_scale(monitorIndex);
         }

         if (this.icon.x >= monitor.x && this.icon.x <= monitor.x + monitor.width * scale && this.icon.y >= monitor.y && this.icon.y <= monitor.y + monitor.height * scale)  {
             this.iconMonitor = monitor;
         }
      });
      if (this.iconMonitor.x == 0 && this.iconMonitor.y == 0 && this.iconMonitor.width == 0 && this.iconMonitor.height == 0) {
         this.iconMonitor = this.monitor;
         // this.icon.x = this.monitor.x + this.monitor.width / 2;
         // this.icon.y = this.monitor.height + this.monitor.y;
      }

      [this.icon.x, this.icon.y, this.icon.width, this.icon.height] = [this.icon.x - this.monitor.x, this.icon.y - this.monitor.y, this.icon.width, this.icon.height];

      if (this.icon.y + this.icon.height >= this.monitor.height - this.EPSILON) {
         this.iconPosition = St.Side.BOTTOM;
         // liquid-glass patch: aim at the middle of the dock, not the screen edge. Uses the dock's height, not the
         // icon's current y, so it is right even while the dock is still rising from below the screen.
         let lgDockH = lgBottomDockHeight(Main.layoutManager.monitors.indexOf(this.iconMonitor));
         if (lgDockH > 0) {
            this.icon.height = Math.round(lgDockH / 2);
            this.icon.y = this.iconMonitor.y + this.iconMonitor.height - this.monitor.y - this.icon.height;
            let lgW = Math.max(8, this.icon.width * LG_NARROW);
            this.icon.x += (this.icon.width - lgW) / 2;
            this.icon.width = lgW;
         } else if (this.toTheBorder) {
            this.icon.y = this.iconMonitor.y + this.iconMonitor.height - this.monitor.y
            this.icon.height = 0;
         }
      } else if (this.icon.x <= this.EPSILON) {
         this.iconPosition = St.Side.LEFT;
         if (this.toTheBorder) {
            this.icon.x = this.iconMonitor.x - this.monitor.x;
            this.icon.width = 0;
         }
      } else if (this.icon.x + this.icon.width >= this.monitor.width - this.EPSILON) {
         this.iconPosition = St.Side.RIGHT;
         if (this.toTheBorder) {
            this.icon.x = this.iconMonitor.x + this.iconMonitor.width - this.monitor.x;
            this.icon.width = 0;
         }
      } else {
         this.iconPosition = St.Side.TOP;
         if (this.toTheBorder) {
            this.icon.y = this.iconMonitor.y - this.monitor.y;
            this.icon.height = 0;
         }
      }

      this.set_n_tiles(this.X_TILES, this.Y_TILES);

      // liquid-glass patch: the genie part is eased in on_tick_elapsed (lgEase); a restore gets an extra jelly settle.
      let lgGenie = this.DURATION + (this.monitor.width * this.monitor.height) / (this.window.width * this.window.height);
      let lgTotal = lgGenie + (this.isMinimizeEffect ? 0 : this.DURATION * LG_SETTLE);
      this.lgGenieFrac = lgGenie / lgTotal;
      this.lgWobble = 0;
      // liquid-glass patch (Stage 32): own clock, started at the first delivered frame. Minimize and restore make the
      // dock, Blur and the window list do work on the main loop; a wall-clock timeline lost its first frames to that.
      // The timeline is only the frame ticker (long, as a safety net); lgRaw() gives the progress.
      this.lgTotalMs = lgTotal;
      this.lgT0 = 0;
      this.timerId = new Clutter.Timeline({ /*actor: this.actor,*/ duration: lgTotal * 4 + 1000 });
      this.newFrameEvent = this.timerId.connect('new-frame', this.on_tick_elapsed.bind(this));
      this.completedEvent = this.timerId.connect('completed', this.destroy.bind(this));
      this.timerId.start();
   }

   lgRaw() {
      let now = GLib.get_monotonic_time() / 1000;
      if (!this.lgT0) this.lgT0 = now;
      return Math.min(1, (now - this.lgT0) / this.lgTotalMs);
   }

   destroy() {
      if (this.timerId) {
         if (this.newFrameEvent) {
            this.timerId.disconnect(this.newFrameEvent);
            this.newFrameEvent = null;
         }
         if (this.completedEvent) {
            this.timerId.disconnect(this.completedEvent);
            this.completedEvent = null;
         }
         this.timerId.stop();   // liquid-glass patch: the ticker runs longer than the animation
         this.timerId = null;
      }

      let actor = this.get_actor();
      if (actor) {
         if (this.paintEvent) {
            actor.disconnect(this.paintEvent);
            this.paintEvent = null;
         }
         actor.remove_effect(this);

         this.destroy_actor(actor);
      }
   }

   vfunc_deform_vertex(w, h, v) {
      if (this.initialized) {
         let propX = w / this.window.width;
         let propY = h / this.window.height;

         if (this.iconPosition == St.Side.LEFT) {
            this.width = this.window.width - this.icon.width + this.window.x * this.k;

            this.x = (this.width - this.j * this.width) * v.tx;  
            this.y = v.ty * this.window.height * (this.x + (this.width - this.x) * (1 - this.k)) / this.width + 
                     v.ty * this.icon.height * (this.width - this.x) / this.width;

            this.offsetX = this.icon.width - this.window.x * this.k;
            this.offsetY = (this.icon.y - this.window.y) * ((this.width - this.x) / this.width) * this.k;

            if (this.EFFECT === EffectType.Sine) {
               this.effectY = Math.sin(this.x / this.width * Math.PI * 4) * this.window.height / 14 * this.k;
            } else {
               this.effectY = Math.sin((0.5 - (this.width - this.x) / this.width) * 2 * Math.PI) * (this.window.y + this.window.height * v.ty - (this.icon.y + this.icon.height * v.ty)) / 7 * this.k;
            }
         } else if (this.iconPosition == St.Side.TOP) {
            this.height = this.window.height - this.icon.height + this.window.y * this.k;

            this.y = (this.height - this.j * this.height) * v.ty;
            this.x = v.tx * this.window.width * (this.y + (this.height - this.y) * (1 - this.k)) / this.height + 
                     v.tx * this.icon.width * (this.height - this.y) / this.height;

            this.offsetX = (this.icon.x - this.window.x) * ((this.height - this.y) / this.height) * this.k;
            this.offsetY = this.icon.height - this.window.y * this.k;

            if (this.EFFECT === EffectType.Sine) {
                this.effectX = Math.sin(this.y / this.height * Math.PI * 4) * this.window.width / 14 * this.k;
            } else {
                this.effectX = Math.sin((0.5 - (this.height - this.y) / this.height) * 2 * Math.PI) * (this.window.x + this.window.width * v.tx - (this.icon.x + this.icon.width * v.tx)) / 7 * this.k;
            }
         } else if (this.iconPosition == St.Side.RIGHT) {
            this.expandWidth = (this.iconMonitor.width - this.icon.width - this.window.x - this.window.width);
            this.fullWidth = (this.iconMonitor.width - this.icon.width - this.window.x) - this.expandWidth * (1 - this.k);
            this.width = this.fullWidth - this.j * this.fullWidth;

            this.x = v.tx * this.width;
            this.y = v.ty * (this.icon.height) +
                     v.ty * (this.window.height - this.icon.height) * (1 - this.j) * (1 - v.tx) +
                     v.ty * (this.window.height - this.icon.height) * (1 - this.k) * (v.tx);

            this.offsetY = (this.icon.y - this.window.y) * (this.x / this.fullWidth) * this.k + (this.icon.y - this.window.y) * this.j;
            this.offsetX = this.iconMonitor.width - this.icon.width - this.window.x - this.width - this.expandWidth * (1 - this.k);

            if (this.EFFECT === EffectType.Sine) {
                this.effectY = Math.sin((this.width - this.x) / this.fullWidth * Math.PI * 4) * this.window.height / 14 * this.k;
            } else {
                this.effectY = Math.sin(((this.width - this.x) / this.fullWidth) * 2 * Math.PI + Math.PI) * (this.window.y + this.window.height * v.ty - (this.icon.y + this.icon.height * v.ty)) / 7 * this.k;
            }
         } else if (this.iconPosition == St.Side.BOTTOM) {
            this.expandHeight = (this.iconMonitor.height - this.icon.height - this.window.y - this.window.height);
            this.fullHeight = (this.iconMonitor.height - this.icon.height - this.window.y) - this.expandHeight * (1 - this.k);
            this.height = this.fullHeight - this.j * this.fullHeight;

            this.y = v.ty * this.height;
            this.x = v.tx * (this.icon.width) +
                     v.tx * (this.window.width - this.icon.width) * (1 - this.j) * (1 - v.ty) +
                     v.tx * (this.window.width - this.icon.width) * (1 - this.k) * (v.ty);

            this.offsetX = (this.icon.x - this.window.x) * (this.y / this.fullHeight) * this.k + (this.icon.x - this.window.x) * this.j;
            this.offsetY = this.iconMonitor.height - this.icon.height - this.window.y - this.height - this.expandHeight * (1 - this.k);

            if (this.EFFECT === EffectType.Sine) {
               this.effectX = Math.sin((this.height - this.y) / this.fullHeight * Math.PI * 4) * this.window.width / 14 * this.k;
            } else {
               this.effectX = Math.sin(((this.height - this.y) / this.fullHeight) * 2 * Math.PI + Math.PI) * (this.window.x + this.window.width * v.tx - (this.icon.x + this.icon.width * v.tx)) / 7 * this.k;
            }
         }

         // liquid-glass patch: jelly jiggle. The side away from the dock moves most; it stretches taller while it
         // gets narrower (and the other way round), with a little sideways sway.
         let lgDX = 0, lgDY = 0;
         if (this.lgWobble && (this.iconPosition == St.Side.BOTTOM || this.iconPosition == St.Side.TOP)) {
            let far = this.iconPosition == St.Side.BOTTOM ? (1 - v.ty) : v.ty;
            let dir = this.iconPosition == St.Side.BOTTOM ? -1 : 1;
            let a = this.lgWobble * LG_JIGGLE;
            lgDY = dir * a * this.window.height * 0.6 * far;
            lgDX = -a * this.window.width * 0.7 * (v.tx - 0.5) * far + a * this.window.width * 0.3 * far * far;
         }
         v.x = (this.x + this.offsetX + this.effectX + lgDX) * propX;
         v.y = (this.y + this.offsetY + this.effectY + lgDY) * propY;
      }
   }
}

);

var MagicLampMinimizeEffect = GObject.registerClass( {GTypeName : `Cjs_MagicLampMinimizeEffect_${Math.floor(Math.random() * 100000) + 1}`},

class MagicLampMinimizeEffect extends AbstractCommonMagicLampEffect {
   _init(settingsData, icon, clone) {
       super._init(settingsData, icon);

       this.k = 0;
       this.j = 0;
       this.isMinimizeEffect = true;
       this.clone = clone;
    }

    destroy_actor(actor) {
       //Main.wm._shellwm.original_completed_minimize(actor);
       global.overlay_group.remove_child(this.clone);
       this.clone.destroy();
    }

   on_tick_elapsed(timer, msecs) {
      if (Main.overview.visible) {
          this.destroy();
          return;   // liquid-glass fix: the effect has no actor any more after destroy()
      }

      // liquid-glass patch: eased genie; the clone fades out over the last LG_FADE of the motion
      let raw = this.lgRaw();
      this.progress = lgEase(raw);
      this.k = this.progress <= this.split ? this.progress * (1 / 1 / this.split) : 1;
      this.j = this.progress > this.split ? (this.progress - this.split) * (1 / 1 / (1 - this.split)) : 0;
      let q = raw / LG_GRAB_PART;
      this.lgWobble = (LG_JIGGLE && q < 1) ? Math.sin(q * 2 * Math.PI) * (1 - q) * 0.8 : 0;
      if (this.clone)
         this.clone.opacity = Math.round(255 * (1 - lgSmooth((this.progress - (1 - LG_FADE)) / LG_FADE)));

      // liquid-glass patch (Stage 32): redraw only the clone that shows this effect, not the whole window group
      // (upstream queued a redraw of every window each frame)
      this.invalidate();
      if (this.clone) this.clone.queue_redraw();
      if (raw >= 1) this.destroy();
   }

   vfunc_modify_paint_volume(pv) {
      return false;
   }
}

);

var MagicLampUnminimizeEffect = GObject.registerClass( {GTypeName : `Cjs_MagicLampUnminimizeEffect_${Math.floor(Math.random() * 100000) + 1}`},

class MagicLampUnminimizeEffect extends AbstractCommonMagicLampEffect {
   _init(settingsData, icon) {
      super._init(settingsData, icon);

      this.k = 1;
      this.j = 1;
      this.isMinimizeEffect = false;
   }

   destroy_actor(actor) {
      //Main.wm._shellwm.original_completed_unminimize(actor);
      actor.opacity = 255;   // liquid-glass patch: end of the fade-in
   }

   on_tick_elapsed(timer, msecs) {
      if (Main.overview.visible) {
         this.destroy();
         return;   // liquid-glass fix: the effect has no actor any more after destroy()
      }

      // liquid-glass patch: the exact reverse of a minimize: eased genie, fade-in over the first LG_FADE
      // (an optional jelly settle follows when LG_SETTLE > 0)
      let raw = this.lgRaw();
      this.progress = lgEase(Math.min(1, raw / this.lgGenieFrac));
      this.k = 1 - (this.progress > (1 - this.split) ? (this.progress - (1 - this.split)) * (1 / 1 / (1 - (1 - this.split))) : 0);
      this.j = 1 - (this.progress <= (1 - this.split) ? this.progress * (1 / 1 / (1 - this.split)) : 1);
      let s = (this.lgGenieFrac < 1 && raw > this.lgGenieFrac) ? (raw - this.lgGenieFrac) / (1 - this.lgGenieFrac) : -1;
      this.lgWobble = (LG_JIGGLE && s >= 0) ? Math.exp(-3.2 * s) * Math.sin(s * 2 * Math.PI * 2.4) : 0;
      this.actor.opacity = Math.round(255 * lgSmooth(this.progress / LG_FADE));

      // liquid-glass patch (Stage 32): invalidate() already redraws this window; no whole-window-group redraw
      this.invalidate();
      if (raw >= 1) this.destroy();
   }

   vfunc_modify_paint_volume(pv) {
      return false;
   }
}

);

let extension = null;
function enable() {
	extension.enable();
}

function disable() {
	extension.disable();
	extension = null;
}

function init(metadata) {
	if(!extension) {
		extension = new CinnamonMagicLamp(metadata);
	}
}