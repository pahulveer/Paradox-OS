#!/usr/bin/env bash
set -euo pipefail

if [ "$EUID" -eq 0 ]; then
    echo "Run this script as your regular user (it calls sudo when needed)."
    exit 1
fi

REPO="$(cd "$(dirname "$0")" && pwd)"
TARGET_USER="${USER:-$(id -un)}"

echo "==> [1/7] Enabling Fedora COPR repositories..."
sudo dnf install -y dnf-plugins-core
while IFS= read -r copr; do
    [ -z "$copr" ] && continue
    sudo dnf copr enable -y "$copr"
done < "$REPO/manifest/coprs.txt"

echo "==> [2/7] Installing Paradox OS packages..."
mapfile -t pkgs < <(grep -vE '^\s*(#|$)' "$REPO/manifest/packages.txt")
if ((${#pkgs[@]})); then
    sudo dnf install -y --skip-unavailable "${pkgs[@]}"
fi
sudo dnf install -y hyprpolkitagent || sudo dnf install -y polkit-kde || sudo dnf install -y lxqt-policykit || true
sudo dnf install -y tuigreet || true

echo "==> [3/7] Installing Manrope & Space Grotesk fonts system-wide..."
sudo mkdir -p /usr/local/share/fonts/paradox
sudo curl -fLo /usr/local/share/fonts/paradox/Manrope.ttf \
  "https://raw.githubusercontent.com/google/fonts/main/ofl/manrope/Manrope%5Bwght%5D.ttf"
sudo curl -fLo /usr/local/share/fonts/paradox/SpaceGrotesk.ttf \
  "https://raw.githubusercontent.com/google/fonts/main/ofl/spacegrotesk/SpaceGrotesk%5Bwght%5D.ttf"
sudo fc-cache -fv >/dev/null

echo "==> [4/7] Linking Paradox OS configs & helpers..."
"$REPO/link.sh"
mkdir -p "$HOME/.local/bin" "$HOME/.config/paradox"
ln -sfn "$REPO/bin/paradox-play" "$HOME/.local/bin/paradox-play"
ln -sfn "$REPO/bin/paradox-clip" "$HOME/.local/bin/paradox-clip"
ln -sfn "$REPO/bin/paradox-firefox-theme" "$HOME/.local/bin/paradox-firefox-theme"
"$REPO/bin/paradox-firefox-theme" || true
ln -sfn "$REPO/bin/paradox-vscode-theme" "$HOME/.local/bin/paradox-vscode-theme"
"$REPO/bin/paradox-vscode-theme" || true
ln -sfn "$REPO/bin/paradox-theme-sync" "$HOME/.local/bin/paradox-theme-sync"
ln -sfn "$REPO/bin/paradox-realm" "$HOME/.local/bin/paradox-realm"
PARADOX_THEME="${PARADOX_THEME:-dark}"
"$REPO/bin/paradox-theme-sync" "$PARADOX_THEME" || true
ln -sfn "$REPO/bin/paradox-realm" "$HOME/.local/bin/paradox-realm"
ln -sfn "$REPO/bin/paradox-winctl" "$HOME/.local/bin/paradox-winctl"
ln -sfn "$REPO/bin/paradox-ws" "$HOME/.local/bin/paradox-ws"
ln -sfn "$REPO/bin/paradox-appctl" "$HOME/.local/bin/paradox-appctl"
ln -sfn "$REPO/bin/paradox-shutter" "$HOME/.local/bin/paradox-shutter"
mkdir -p "$HOME/.config/environment.d"
ln -sfn "$REPO/config/environment.d/paradox-render.conf" "$HOME/.config/environment.d/paradox-render.conf"
ln -sfn "$REPO/bin/paradox-shutter" "$HOME/.local/bin/shutter"
mkdir -p "$HOME/.config/environment.d"
ln -sfn "$REPO/config/environment.d/paradox-render.conf" "$HOME/.config/environment.d/paradox-render.conf"
ln -sfn "$REPO/bin/paradox-shutter" "$HOME/.local/bin/paradox-shot"
mkdir -p "$HOME/.config/environment.d"
ln -sfn "$REPO/config/environment.d/paradox-render.conf" "$HOME/.config/environment.d/paradox-render.conf"

# Keep repo immutable: qt6ct/qt5ct point to ~/.config/paradox/qt-active.conf managed by paradox-theme-sync
ln -sfn "$REPO/bin/paradox-realm" "$HOME/.local/bin/paradox-realm"

echo "==> [5/7] Installing PAM lock rule & Plymouth splash..."
sudo install -Dm644 "$REPO/system/pam.d/paradox-lock" /etc/pam.d/paradox-lock
sudo mkdir -p /usr/share/plymouth/themes/paradox
sudo cp -r "$REPO/system/plymouth/paradox/." /usr/share/plymouth/themes/paradox/
sudo plymouth-set-default-theme paradox -R
sudo grubby --update-kernel=ALL --args="quiet splash"

echo "==> [6/7] Configuring greetd for user: $TARGET_USER..."
sed "s/^user = \".*\"/user = \"$TARGET_USER\"/" "$REPO/system/greetd/config.toml" \
  | sudo tee /etc/greetd/config.toml >/dev/null
# Keep default_session owned by greetd user
sudo sed -i '/^\[default_session\]/,/^$/ s/^user = .*/user = "greetd"/' /etc/greetd/config.toml

sudo systemctl disable kmsconvt@tty1.service 2>/dev/null || true
sudo systemctl disable getty@tty1.service 2>/dev/null || true
sudo systemctl set-default graphical.target
sudo systemctl enable greetd.service

echo "==> [7/7] Detecting hardware environment..."
if systemd-detect-virt -q; then
    echo "VM detected ($(systemd-detect-virt)): keeping software cursor & VFR defaults, and disabling Xwayland Glamor for SVGA3D."
    grep -q "XWAYLAND_NO_GLAMOR" /etc/environment || echo "XWAYLAND_NO_GLAMOR=1" | sudo tee -a /etc/environment >/dev/null
else
    echo "Bare metal detected: ready for hardware cursors, VRR, and live GPU/CPU thermals."
fi

echo "Paradox OS installation complete. Reboot to launch into Hyprland."

echo "==> [Extra] Setting up Windows compatibility & bare-metal GPU hooks..."
"$REPO/bin/paradox-compat-setup"
"$REPO/bin/paradox-gpu-setup"
