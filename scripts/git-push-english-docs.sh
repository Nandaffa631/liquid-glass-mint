#!/bin/bash
# Commit the English docs (README, INVENTORY, SUMMARY replacing RINGKASAN-LENGKAP) and push.
set -euo pipefail
cd "$HOME/liquid-glass-project"
git rm -q --cached RINGKASAN-LENGKAP.md 2>/dev/null || true
rm -f RINGKASAN-LENGKAP.md
git add README.md INVENTORY.md SUMMARY.md
git add -u
git status --short
git commit -q -F - <<'EOF'
Docs in English

README, INVENTORY and the full summary are now in English (the summary
moves from RINGKASAN-LENGKAP.md to SUMMARY.md), and they describe the
current state: Mac Dock FX 1.12, the Magic Lamp patch, Glass Motion,
Windows Keys, GTK4 theming and the dock settings that passed the tests.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
git log --oneline -2
git push 2>&1 | tail -2
git ls-remote origin main
echo PUSH-DONE
