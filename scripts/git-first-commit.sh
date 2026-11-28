#!/bin/bash
# First commit of the project and the GitHub remote (no push).
set -euo pipefail
cd "$HOME/liquid-glass-project"
git config user.name "Nandaffa631"
git config user.email "Nandaffa631@users.noreply.github.com"
git remote get-url origin >/dev/null 2>&1 || git remote add origin git@github.com:Nandaffa631/liquid-glass-mint.git
git add -A
echo "files staged: $(git diff --cached --name-only | wc -l)"
echo "outside the code folders:"; git diff --cached --name-only | grep -v -E "^(applets|apps|desklets|extensions|scripts|standby|theme)/" || true
git commit -q -F - <<'EOF'
Liquid Glass for Linux Mint Cinnamon

macOS Tahoe / Liquid Glass look for Linux Mint 22.3 with Cinnamon 6.6 (X11):
floating glass top bar and dock, genie minimize (patched Magic Lamp),
one motion system for open/close/maximize (Glass Motion), Control Center
applet, glass desktop widgets and the Widgets editor app, StandBy clock,
Windows-style shortcuts, light/dark switching, and every stage's install
and rollback script. CHANGELOG.md records each change and how to undo it.

Backups, screenshots, raw reports and third-party downloads stay local
(.gitignore).

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
git log --oneline -1
echo "tracked files: $(git ls-files | wc -l)"
git remote -v | head -1
echo COMMIT-OK
