#!/bin/bash
# Read-only: does Muffin's MetaWindowActor have a first-frame signal?
ev() { gdbus call --session --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "$1"; }
ev "const GObject = imports.gi.GObject; const Meta = imports.gi.Meta; let t = Meta.WindowActor.\$gtype; ['first-frame', 'effects-completed', 'damaged', 'thawed'].map(s => s + '=' + GObject.signal_lookup(s, t)).join(' ')"
