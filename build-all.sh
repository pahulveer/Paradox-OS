#!/usr/bin/env bash
set -euo pipefail

REPO="$HOME/Paradox-OS"
BIN_DIR="$HOME/.local/bin"
APP_DIR="$HOME/.local/share/applications"
mkdir -p "$BIN_DIR" "$APP_DIR"

echo "==> Building Paradox Wallpaper Generator & Rendering 10 Realm Wallpapers"
cmake -S "$REPO/lib/paradox-ui/wallgen" -B "$REPO/lib/paradox-ui/wallgen/build" -DCMAKE_BUILD_TYPE=Release
cmake --build "$REPO/lib/paradox-ui/wallgen/build" -j"$(nproc)"
QT_QPA_PLATFORM=offscreen "$REPO/lib/paradox-ui/wallgen/build/paradox-wallgen"

APPS=(rift pulse vault odin aether scribe prism folio echo)
for app in "${APPS[@]}"; do
    echo "==> Building $app"
    cmake -S "$REPO/apps/$app" -B "$REPO/apps/$app/build" -DCMAKE_BUILD_TYPE=Release
    cmake --build "$REPO/apps/$app/build" -j"$(nproc)"
    ln -sfn "$REPO/apps/$app/build/$app" "$BIN_DIR/$app"
done

echo "==> Linking Paradox CLI & System Orchestration Scripts"
for script in "$REPO"/bin/*; do
    [ -f "$script" ] || continue
    chmod +x "$script"
    ln -sfn "$script" "$BIN_DIR/$(basename "$script")"
done
ln -sfn "$BIN_DIR/paradox-shutter" "$BIN_DIR/shutter"
ln -sfn "$BIN_DIR/paradox-shutter" "$BIN_DIR/paradox-shot"
ln -sfn "$BIN_DIR/rift" "$BIN_DIR/paradox-files"

echo "==> Registering Desktop Entries & Default MIME Associations"
for desktop in "$REPO"/config/applications/*.desktop; do
    [ -f "$desktop" ] || continue
    sed -E "s|/home/[^/]+/\.local/bin|$BIN_DIR|g" "$desktop" > "$APP_DIR/$(basename "$desktop")"
done
if [ -f "$REPO/config/environment.d/paradox-render.conf" ]; then
    mkdir -p "$HOME/.config/environment.d"
    sed -E "s|/home/[^/]+/Paradox-OS|$REPO|g" "$REPO/config/environment.d/paradox-render.conf" > "$HOME/.config/environment.d/paradox-render.conf"
fi
update-desktop-database "$APP_DIR" 2>/dev/null || true

xdg-mime default rift.desktop inode/directory 2>/dev/null || true
xdg-mime default scribe.desktop text/plain text/markdown 2>/dev/null || true
xdg-mime default prism.desktop image/png image/jpeg image/webp 2>/dev/null || true
xdg-mime default folio.desktop application/pdf 2>/dev/null || true
xdg-mime default echo.desktop video/mp4 video/x-matroska audio/mpeg audio/flac 2>/dev/null || true

echo "==> Initializing Active Realm"
"$BIN_DIR/paradox-realm" status >/dev/null 2>&1 || "$BIN_DIR/paradox-realm" set moss dark
"$BIN_DIR/paradox-doctor"
