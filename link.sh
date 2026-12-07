#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_SRC="$REPO_DIR/config"
CONFIG_DST="${XDG_CONFIG_HOME:-$HOME/.config}"

mkdir -p "$CONFIG_DST" "$CONFIG_DST/paradox"

TARGETS=(quickshell hypr foot fastfetch gtk-3.0 gtk-4.0 qt6ct qt5ct)

for name in "${TARGETS[@]}"; do
    src="$CONFIG_SRC/$name"
    dst="$CONFIG_DST/$name"
    if [ ! -e "$src" ]; then
        echo "Skipping missing source: $src" >&2
        continue
    fi
    if [ -e "$dst" ] && [ ! -L "$dst" ]; then
        backup_dir="$CONFIG_DST/paradox_backup"
        mkdir -p "$backup_dir"
        mv "$dst" "$backup_dir/${name}.$(date +%Y%m%d-%H%M%S)"
    fi
    ln -sfn "$src" "$dst"
    echo "Linked: $dst -> $src"
done
