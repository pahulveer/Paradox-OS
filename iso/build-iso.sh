#!/usr/bin/env bash
set -euo pipefail

REPO="$HOME/Paradox-OS"
ISO_DIR="$REPO/iso"
STAGE="/tmp/paradox-iso-stage"
OUT_DIR="$ISO_DIR/out"
RELEASEVER="$(rpm -E %fedora)"
ISO_NAME="Paradox-OS-1.0-Fedora${RELEASEVER}-x86_64.iso"

echo "==> [1/4] Building all Paradox OS C++20/Qt6 binaries & Realm wallpapers"
"$REPO/build-all.sh"

if [ -d "$REPO/apps/paradox-gate" ]; then
    cmake -S "$REPO/apps/paradox-gate" -B "$REPO/apps/paradox-gate/build" -DCMAKE_BUILD_TYPE=Release
    cmake --build "$REPO/apps/paradox-gate/build" -j"$(nproc)"
fi

"$ISO_DIR/sync-host-apps.sh"
echo "==> [2/4] Staging Paradox OS payload into $STAGE"
rm -rf "$STAGE"
mkdir -p "$STAGE/opt/paradox-os" \
         "$STAGE/usr/local/bin" \
         "$STAGE/usr/local/share/paradox-gate" \
         "$STAGE/var/lib/paradox-gate" \
         "$STAGE/etc/greetd" \
         "$STAGE/etc/skel/.local/bin" \
         "$STAGE/etc/skel/.local/lib/hyprland" \
         "$STAGE/etc/skel/.local/share/applications" \
         "$STAGE/etc/skel/.config/environment.d" \
         "$STAGE/etc/skel/.config/hypr" \
         "$STAGE/etc/skel/.config/foot" \
         "$STAGE/etc/skel/.config/quickshell" \
         "$STAGE/etc/skel/.config/paradox"

# Copy repo runtime directories (excluding build directories & iso output)
cp -a "$REPO/bin" "$STAGE/opt/paradox-os/"
cp -a "$REPO/lib" "$STAGE/opt/paradox-os/"
cp -a "$REPO/assets" "$STAGE/opt/paradox-os/"
cp -a "$REPO/config" "$STAGE/opt/paradox-os/"
rm -rf "$STAGE/opt/paradox-os/lib/paradox-ui/wallgen/build"

# Stage QML UI files for each native app so relative or /opt paths resolve
mkdir -p "$STAGE/opt/paradox-os/apps"
for app in odin rift pulse vault aether scribe prism folio echo warp; do
    if [ -d "$REPO/apps/$app/qml" ]; then
        mkdir -p "$STAGE/opt/paradox-os/apps/$app"
        cp -a "$REPO/apps/$app/qml" "$STAGE/opt/paradox-os/apps/$app/"
    fi
done

# Install system-wide Paradox Gate greeter & Realm state
install -m 755 "$REPO/apps/paradox-gate/build/paradox-gate" "$STAGE/usr/local/bin/paradox-gate"
install -m 644 "$REPO/apps/paradox-gate/qml/Main.qml" "$STAGE/usr/local/share/paradox-gate/Main.qml"
cp -f "$REPO/assets/wallpapers/moss-dark.png" "$STAGE/var/lib/paradox-gate/wallpaper.png"
python3 - << 'PY'
import json, os
src = os.path.expanduser("~/.config/paradox/realm.json")
data = json.load(open(src)) if os.path.isfile(src) else {"id": "moss", "name": "Moss", "tagline": "Organic Sanctuary", "light": False, "cardRadius": 12, "pillRadius": 8, "borderWidth": 1, "specularRim": False}
data["wallpaper"] = "/var/lib/paradox-gate/wallpaper.png"
with open("/tmp/paradox-iso-stage/var/lib/paradox-gate/realm.json", "w") as f:
    json.dump(data, f, indent=2)
PY

cat << 'EOF_GREETD_HYPR' > "$STAGE/etc/greetd/hyprland.conf"
monitor = ,preferred,auto,1
misc {
    disable_hyprland_logo = true
    disable_splash_rendering = true
}
cursor {
    no_hardware_cursors = 1
}
env = QT_QPA_PLATFORM,wayland
env = QT_QUICK_BACKEND,software
env = QT_WAYLAND_DISABLE_WINDOWDECORATION,1
env = QT_SCALE_FACTOR_ROUNDING_POLICY,PassThrough
env = QML_IMPORT_PATH,/opt/paradox-os/lib/paradox-ui/qml
exec-once = /usr/local/bin/paradox-gate; hyprctl dispatch exit
EOF_GREETD_HYPR

cat << 'EOF_GREETD_TOML' > "$STAGE/etc/greetd/config.toml"
[terminal]
vt = 1

[default_session]
command = "Hyprland -c /etc/greetd/hyprland.conf"
user = "greeter"
EOF_GREETD_TOML

# Populate /etc/skel for liveuser and any newly created accounts
ln -sfn /opt/paradox-os "$STAGE/etc/skel/Paradox-OS"

for app in odin rift pulse vault aether scribe prism folio echo warp; do
    if [ -x "$REPO/apps/$app/build/$app" ]; then
        install -m 755 "$REPO/apps/$app/build/$app" "$STAGE/usr/local/bin/$app"
        ln -sfn "/usr/local/bin/$app" "$STAGE/etc/skel/.local/bin/$app"
    fi
done
ln -sfn /usr/local/bin/odin "$STAGE/etc/skel/.local/bin/nexus"
ln -sfn /usr/local/bin/rift "$STAGE/etc/skel/.local/bin/paradox-files"

for script in "$REPO"/bin/*; do
    [ -f "$script" ] || continue
    bname="$(basename "$script")"
    install -m 755 "$script" "$STAGE/usr/local/bin/$bname"
    ln -sfn "/usr/local/bin/$bname" "$STAGE/etc/skel/.local/bin/$bname"
done
ln -sfn /usr/local/bin/paradox-shutter "$STAGE/etc/skel/.local/bin/shutter"
ln -sfn /usr/local/bin/paradox-shutter "$STAGE/etc/skel/.local/bin/paradox-shot"

# Include pre-built hyprbars.so plugin if present on host
if [ -f "$HOME/.local/lib/hyprland/hyprbars.so" ]; then
    install -m 755 "$HOME/.local/lib/hyprland/hyprbars.so" "$STAGE/etc/skel/.local/lib/hyprland/hyprbars.so"
fi

# Stage .desktop launchers with user-agnostic /usr/local/bin paths
for desk in "$REPO"/config/applications/*.desktop; do
    [ -f "$desk" ] || continue
    out_desk="$STAGE/etc/skel/.local/share/applications/$(basename "$desk")"
    sed -E "s|$HOME/\.local/bin|/usr/local/bin|g" "$desk" > "$out_desk"
done

# Stage environment, Hyprland, Foot, Quickshell, and default Moss Realm configs
cat << 'EOF_ENV' > "$STAGE/etc/skel/.config/environment.d/paradox-render.conf"
QT_QPA_PLATFORM=wayland
QT_WAYLAND_DISABLE_WINDOWDECORATION=1
QT_SCALE_FACTOR_ROUNDING_POLICY=PassThrough
QML_IMPORT_PATH=/opt/paradox-os/lib/paradox-ui/qml
QML2_IMPORT_PATH=/opt/paradox-os/lib/paradox-ui/qml
LANG=en_US.UTF-8
LC_CTYPE=en_US.UTF-8
EOF_ENV

ln -sfn /opt/paradox-os/config/hypr/hyprland.lua "$STAGE/etc/skel/.config/hypr/hyprland.lua"
ln -sfn /opt/paradox-os/config/hypr/window-system.lua "$STAGE/etc/skel/.config/hypr/window-system.lua"
ln -sfn /opt/paradox-os/config/foot/foot.ini "$STAGE/etc/skel/.config/foot/foot.ini"
ln -sfn /opt/paradox-os/config/quickshell "$STAGE/etc/skel/.config/quickshell/paradox"
cp -f "$STAGE/var/lib/paradox-gate/realm.json" "$STAGE/etc/skel/.config/paradox/realm.json"
for cfg_file in pinned-apps.json odin-overrides.lua warp-library.json sound.json gamemode.json theme-mode; do
    if [ -f "$HOME/.config/paradox/$cfg_file" ]; then
        cp -f "$HOME/.config/paradox/$cfg_file" "$STAGE/etc/skel/.config/paradox/$cfg_file"
    fi
done
if [ -f "$HOME/.zshrc" ]; then
    cp -f "$HOME/.zshrc" "$STAGE/etc/skel/.zshrc"
fi
printf "/opt/paradox-os/assets/wallpapers/moss-dark.png\n" > "$STAGE/etc/skel/.config/paradox/wallpaper"

echo "==> [3/4] Running livemedia-creator (--no-virt) to build $ISO_NAME"
# livemedia-creator requires --resultdir to NOT exist prior to invocation
sudo rm -rf "$OUT_DIR" /var/tmp/lmc*

ORIG_SELINUX="$(getenforce 2>/dev/null || echo Disabled)"
cleanup() {
    if [ "$ORIG_SELINUX" = "Enforcing" ]; then
        sudo setenforce 1 2>/dev/null || true
    fi
}
trap cleanup EXIT

if [ "$ORIG_SELINUX" = "Enforcing" ]; then
    sudo setenforce 0
fi

sudo livemedia-creator \
  --ks "$ISO_DIR/paradox-live-synced.ks" \
  --no-virt \
  --resultdir "$OUT_DIR" \
  --project "Paradox-OS" \
  --make-iso \
  --iso-only \
  --iso-name "$ISO_NAME" \
  --releasever "$RELEASEVER" \
  --volid "PARADOX_OS_LIVE"

sudo chown -R "$USER:$USER" "$OUT_DIR"
rm -rf "$STAGE"

echo "==> [4/4] ISO Build Complete!"
ls -lh "$OUT_DIR/$ISO_NAME"
