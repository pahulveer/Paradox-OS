#!/usr/bin/env bash
set -euo pipefail
REPO="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$HOME/.config" "$HOME/.config/paradox"

for dir in "$REPO"/config/*; do
    name="$(basename "$dir")"
    target="$HOME/.config/$name"
    if [ -d "$target" ] && [ ! -L "$target" ]; then
        mv "$target" "${target}.bak.$(date +%s)"
    fi
    ln -sfn "$dir" "$target"
    echo "Linked $target -> $dir"
done
