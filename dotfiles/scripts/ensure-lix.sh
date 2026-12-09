#!/usr/bin/env bash
# Ensure Lix (Nix) is installed idempotently.
set -euo pipefail

if command -v nix >/dev/null 2>&1 || [ -x /nix/var/nix/profiles/default/bin/nix ]; then
    echo "[lix] nix is already installed."
    exit 0
fi

echo "[lix] nix not found; installing Lix..."
curl -sSf -L https://install.lix.systems/lix | sh -s -- install --no-confirm
echo "[lix] Lix installation complete."
