#!/bin/bash
# Push the project to github.com/Nandaffa631/liquid-glass-mint over SSH.
set -uo pipefail
cd "$HOME/liquid-glass-project"
echo "local key: $(ssh-keygen -lf "$HOME/.ssh/id_ed25519_github.pub" | awk '{print $2}')"
echo "== auth check"
ssh -T git@github.com 2>&1 | head -2
echo "== push"
git push -u origin main 2>&1 | tail -6
echo "== remote"
git ls-remote origin main
echo PUSH-DONE
