#!/usr/bin/env bash
set -euo pipefail
REPO="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$HOME/.config"

for item in "$REPO"/config/*; do
    name="$(basename "$item")"
    target="$HOME/.config/$name"
    if [ -e "$target" ] && [ ! -L "$target" ]; then
        mv "$target" "${target}.bak.$(date +%s)"
    fi
    ln -sfn "$item" "$target"
    echo "Linked $target -> $item"
done
ln -sfn "$REPO/shell/zshrc" "$HOME/.zshrc"
