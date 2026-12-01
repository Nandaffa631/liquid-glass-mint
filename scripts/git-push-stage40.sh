#!/bin/bash
# Commit Stage 40 (LocalSend as a Glass Widgets card) and push.
set -euo pipefail
cd "$HOME/liquid-glass-project"
git add -A
git status --short
git commit -q -F - <<'MSG'
LocalSend widget becomes a Glass Widgets card

LocalSend is now a fifth Glass Widgets kind: same glass card as the
clock, calendar, system and now-playing widgets, added, moved and
removed in the Widgets app. Click it to pick files.

Cinnamon does not pass dropped files to desklets, so the card writes
its screen rect to ~/.cache/glass-widgets/localsend.json and
glass-localsend-drop no longer shows its own window: while a drag is
going on it puts a drop target exactly over the card, above all
windows, and hides again afterwards. Also fixes the card's title and
second line, which never showed (Pango has no rgba() colours).

Tested with scripts/test-stage40.sh: file picker on click, the Widgets
app preview, and a real XDND drop onto the card under a maximized
window.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
git log --oneline -1
git push 2>&1 | tail -1
git ls-remote origin main
echo PUSH-DONE
