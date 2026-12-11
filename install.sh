#!/usr/bin/env bash
set -euo pipefail

REPO="$HOME/Paradox-OS"

echo "==> Installing Paradox OS System & Qt6 Dependencies"
sudo dnf install -y \
  "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm" \
  2>/dev/null || true

sudo dnf install -y --skip-unavailable \
  hyprland quickshell greetd foot zsh starship \
  qt6-qtbase-devel qt6-qtdeclarative-devel qt6-qtsvg-devel qt6-qtmultimedia-devel \
  poppler-qt6-devel cmake gcc-c++ pkgconf-pkg-config \
  polkit-kde udiskie udisks2 power-profiles-daemon \
  grim slurp swappy wf-recorder wl-clipboard cliphist \
  pulseaudio-utils wireplumber bluez NetworkManager brightnessctl wlsunset hyprsunset \
  zip unzip p7zip p7zip-plugins tar smartmontools dosfstools e2fsprogs btrfs-progs ntfsprogs \
  flatpak papirus-icon-theme google-noto-sans-fonts jetbrains-mono-fonts

sudo systemctl enable --now bluetooth NetworkManager udisks2 power-profiles-daemon 2>/dev/null || true

echo "==> Linking Configuration Directories"
mkdir -p "$HOME/.config/environment.d" "$HOME/.config/foot" "$HOME/.config/hypr" \
         "$HOME/.config/quickshell" "$HOME/.config/nvim" "$HOME/.config/btop/themes" \
         "$HOME/.config/qt6ct/colors" "$HOME/.config/qt5ct/colors" \
         "$HOME/.config/gtk-3.0" "$HOME/.config/gtk-4.0" "$HOME/.config/yazi"

ln -sfn "$REPO/config/hypr/hyprland.lua" "$HOME/.config/hypr/hyprland.lua"
ln -sfn "$REPO/config/hypr/window-system.lua" "$HOME/.config/hypr/window-system.lua"
ln -sfn "$REPO/config/foot/foot.ini" "$HOME/.config/foot/foot.ini"
ln -sfn "$REPO/config/quickshell" "$HOME/.config/quickshell/paradox" 2>/dev/null || true
[ -d "$REPO/config/nvim" ] && ln -sfn "$REPO/config/nvim/init.lua" "$HOME/.config/nvim/init.lua" && ln -sfn "$REPO/config/nvim/colors" "$HOME/.config/nvim/colors"
[ -f "$REPO/config/btop/themes/paradox.theme" ] && ln -sfn "$REPO/config/btop/themes/paradox.theme" "$HOME/.config/btop/themes/paradox.theme"
[ -f "$REPO/config/yazi/theme.toml" ] && ln -sfn "$REPO/config/yazi/theme.toml" "$HOME/.config/yazi/theme.toml"
for g in gtk-3.0 gtk-4.0; do
    [ -d "$REPO/config/$g" ] && ln -sfn "$REPO/config/$g/gtk.css" "$HOME/.config/$g/gtk.css"
done

"$REPO/build-all.sh"

echo "==> Building & Installing Paradox Gate Greeter"
if [ -d "$REPO/apps/paradox-gate" ]; then
    cmake -S "$REPO/apps/paradox-gate" -B "$REPO/apps/paradox-gate/build" -DCMAKE_BUILD_TYPE=Release
    cmake --build "$REPO/apps/paradox-gate/build" -j"$(nproc)"
    sudo mkdir -p /usr/local/share/paradox-gate /usr/local/share/paradox-ui/qml /var/lib/paradox-gate /etc/greetd
    sudo install -m 755 "$REPO/apps/paradox-gate/build/paradox-gate" /usr/local/bin/paradox-gate
    sudo install -m 644 "$REPO/apps/paradox-gate/qml/Main.qml" /usr/local/share/paradox-gate/Main.qml
    sudo cp -r "$REPO/lib/paradox-ui/qml/." /usr/local/share/paradox-ui/qml/
    sudo chmod -R a+rX /usr/local/share/paradox-ui /usr/local/share/paradox-gate
    sudo chown -R "$USER:$USER" /var/lib/paradox-gate
    sudo chmod 755 /var/lib/paradox-gate
fi

[ -x "$REPO/bin/paradox-firefox-theme" ] && "$REPO/bin/paradox-firefox-theme" || true
[ -x "$REPO/bin/paradox-vscode-theme" ] && "$REPO/bin/paradox-vscode-theme" || true

echo "==> Paradox OS installation complete!"
