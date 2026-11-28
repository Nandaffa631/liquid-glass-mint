#!/bin/bash
# Creates an SSH key used only for GitHub (no passphrase), registers it for github.com in ~/.ssh/config, and adds
# GitHub's published ed25519 host key to known_hosts after checking its fingerprint. Prints the public key.
set -euo pipefail
K="$HOME/.ssh/id_ed25519_github"
mkdir -p "$HOME/.ssh"; chmod 700 "$HOME/.ssh"
if [ ! -f "$K" ]; then
    ssh-keygen -q -t ed25519 -N "" -C "liquid-glass-mint push from $(hostname)" -f "$K"
    echo "created $K"
else
    echo "exists: $K"
fi
if ! grep -q "IdentityFile $K" "$HOME/.ssh/config" 2>/dev/null; then
    printf '\nHost github.com\n    HostName github.com\n    User git\n    IdentityFile %s\n    IdentitiesOnly yes\n' "$K" >> "$HOME/.ssh/config"
    chmod 600 "$HOME/.ssh/config"; echo "added github.com to ~/.ssh/config"
fi
# GitHub's documented ed25519 host key fingerprint
WANT="SHA256:+DiY3wvvV6TuJJhbpZisF/zLDA0zPMSvHdkr4UvCOqU"
HK=$(ssh-keyscan -t ed25519 github.com 2>/dev/null)
GOT=$(echo "$HK" | ssh-keygen -lf - | awk '{print $2}')
if [ "$GOT" = "$WANT" ]; then
    grep -qF "$HK" "$HOME/.ssh/known_hosts" 2>/dev/null || echo "$HK" >> "$HOME/.ssh/known_hosts"
    echo "github.com host key verified: $GOT"
else
    echo "ABORT: github.com host key fingerprint $GOT does not match $WANT"; exit 1
fi
echo "PUBLIC KEY:"; cat "$K.pub"
