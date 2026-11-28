#!/bin/bash
# Read-only: vertical layout inside the dock pill (panel -> boxes -> window list -> app buttons -> icons), so the
# icons' top and bottom gaps can be compared.
P="$HOME/liquid-glass-project"
exec > >(tee "$P/reports/probe-dock-layout.txt") 2>&1
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
ev "let p = Main.panelManager.panels.find(p => p && p.panelPosition == 1); let out = ['panel y=' + p.actor.y + ' h=' + p.actor.height + ' style.padding/border: ' + JSON.stringify(p.actor.get_theme_node().get_padding(0)) + '/' + p.actor.get_theme_node().get_padding(2) + ' border ' + p.actor.get_theme_node().get_border_width(0)]; ['_leftBox', '_centerBox', '_rightBox'].forEach(n => { let b = p[n]; if (b) out.push(n + ' y=' + b.y + ' h=' + b.height + ' children=' + b.get_n_children()); }); let AM = imports.ui.appletManager; let a = (AM.getRunningInstancesForUuid('grouped-window-list@cinnamon.org') || []).find(a => a.panel === p); if (a) { out.push('applet actor y=' + a.actor.y + ' h=' + a.actor.height); let ws = a.workspaces.find(w => w && w.appGroups && w.appGroups.length); if (ws) ws.appGroups.slice(0, 3).forEach((g, i) => { let rel = 0; for (let q = g.actor; q && q !== p.actor; q = q.get_parent()) rel += q.y; out.push('app' + i + ' button y-in-panel=' + rel + ' h=' + g.actor.height + ' pad-top=' + g.actor.get_theme_node().get_padding(1) + ' pad-bottom=' + g.actor.get_theme_node().get_padding(3) + ' style-class=' + g.actor.get_style_class_name()); let icon = g.iconBox || g.icon; if (icon) { let r2 = 0; for (let q = icon; q && q !== p.actor; q = q.get_parent()) r2 += q.y; out.push('   icon y-in-panel=' + r2 + ' h=' + icon.height + ' w=' + icon.width); } }); } out.join(' || ')" | sed 's/ || /\n/g'
P2="$HOME/.local/share/cinnamon/extensions"
grep -n -E "padding|margin|translation_y|y_align" "$P2/mac-dock-fx@liquid-glass/extension.js" | head -20
grep -n -A6 -E "grouped-window-list.*(appGroup|\.grouped|window-list-item)|\.grouped-window-list-item-box" "$HOME/.themes/LiquidGlass-Dark/cinnamon/cinnamon.css" | head -40
echo DONE
