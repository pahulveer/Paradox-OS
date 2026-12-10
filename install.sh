#!/usr/bin/env bash
set -euo pipefail

REPO="$HOME/Paradox-OS"

echo "==> Installing Paradox OS System & Qt6 Dependencies"
sudo dnf install -y \
  "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm" \
  2>/dev/null || true

sudo dnf install -y --skip-unavailable \
  hyprland quickshell foot zsh starship \
  qt6-qtbase-devel qt6-qtdeclarative-devel qt6-qtsvg-devel qt6-qtmultimedia-devel \
  poppler-qt6-devel cmake gcc-c++ pkgconf-pkg-config \
  polkit-kde udiskie udisks2 power-profiles-daemon \
  grim slurp swappy wf-recorder wl-clipboard cliphist \
  pulseaudio-utils wireplumber bluez NetworkManager brightnessctl wlsunset hyprsunset \
  zip unzip p7zip p7zip-plugins tar smartmontools dosfstools e2fsprogs btrfs-progs ntfsprogs \
  flatpak papirus-icon-theme google-noto-sans-fonts jetbrains-mono-fonts

sudo systemctl enable --now bluetooth NetworkManager udisks2 power-profiles-daemon 2>/dev/null || true

echo "==> Linking Configuration Directories"
mkdir -p "$HOME/.config/environment.d" "$HOME/.config/foot" "$HOME/.config/hypr" "$HOME/.config/quickshell"
ln -sfn "$REPO/config/environment.d/paradox-render.conf" "$HOME/.config/environment.d/paradox-render.conf"
ln -sfn "$REPO/config/hypr/hyprland.lua" "$HOME/.config/hypr/hyprland.lua"
ln -sfn "$REPO/config/hypr/window-system.lua" "$HOME/.config/hypr/window-system.lua"
ln -sfn "$REPO/config/foot/foot.ini" "$HOME/.config/foot/foot.ini"
ln -sfn "$REPO/config/quickshell" "$HOME/.config/quickshell/paradox" 2>/dev/null || true

"$REPO/build-all.sh"
echo "==> Paradox OS installation complete!"
