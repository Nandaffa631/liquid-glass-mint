#!/bin/bash
# Commit Stage 38 (dock 2.67 s, Big Brother Eye) and push.
set -euo pipefail
cd "$HOME/liquid-glass-project"
git add -A
git status --short
git commit -q -F - <<'EOF'
Dock hides after 2.67 s; animated Big Brother eye

- Dock hide delay 5.5 s -> 2.67 s (measured: sinks 2.84 s after the
  pointer leaves, fade included).
- New extension big-brother-eye@liquid-glass: the menu eye follows the
  pointer, blinks, sweeps like a surveillance camera when idle, dilates
  when the pointer is near and narrows on hover. Tooltip: BIG BROTHER IS
  WATCHING YOU.
- Tests: scripts/test-dock-hide-delay.sh, scripts/test-eye.sh.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
git log --oneline -1
git push 2>&1 | tail -1
git ls-remote origin main
echo PUSH-DONE
