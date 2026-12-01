#!/bin/bash
# Commit Stage 39 (LocalSend drop widget) and push.
set -euo pipefail
cd "$HOME/liquid-glass-project"
git add -A
git status --short
git commit -q -F - <<'EOF'
LocalSend drop widget on the desktop

A glass card (scripts/glass-localsend-drop, autostarted): drop files or
folders on it and they open in LocalSend's Send page, also when LocalSend
is already running; click it to pick files; drag it to move it. While any
drag is in progress it rises above all windows (XFixes reports a new
XdndSelection owner), so it also works over maximized apps.

Tested with a real XDND drag from a test window onto the widget while a
maximized window covered it (scripts/test-localsend-drop.sh).

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
git log --oneline -1
git push 2>&1 | tail -1
git ls-remote origin main
echo PUSH-DONE
