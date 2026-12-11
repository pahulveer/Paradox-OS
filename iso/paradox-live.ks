# Paradox OS — Bootable Live ISO Kickstart Definition
lang en_US.UTF-8
keyboard us
timezone UTC
selinux --permissive
firewall --enabled --service=mdns,ssh
services --enabled="NetworkManager,bluetooth,udisks2,power-profiles-daemon,greetd" --disabled="gdm,sddm,lightdm"
network --bootproto=dhcp --device=link --activate
rootpw --lock
shutdown

# Live squashfs root sizing (10 GB virtual root image compressed into Live ISO)
zerombr
clearpart --all --initlabel
part / --size=10240 --fstype="ext4"

# Fedora & RPM Fusion repositories
url --mirrorlist="https://mirrors.fedoraproject.org/metalink?repo=fedora-$releasever&arch=$basearch"
repo --name="updates" --mirrorlist="https://mirrors.fedoraproject.org/metalink?repo=updates-released-f$releasever&arch=$basearch"
repo --name="rpmfusion-free" --mirrorlist="https://mirrors.rpmfusion.org/metalink?repo=free-fedora-$releasever&arch=$basearch"
repo --name="rpmfusion-free-updates" --mirrorlist="https://mirrors.rpmfusion.org/metalink?repo=free-fedora-updates-released-$releasever&arch=$basearch"

%packages --ignoremissing
@core
@standard
@hardware-support
@fonts
kernel
kernel-modules
kernel-modules-extra
dracut-live
livesys-scripts
grub2-pc
grub2-efi-x64
grub2-efi-x64-cdboot
shim-x64
efibootmgr
syslinux

# Graphical Live Installer (Anaconda WebUI + GTK Fallback)
@anaconda-tools
anaconda-live
anaconda-webui
anaconda-install-env-deps
anaconda-gui
zenity
firefox
xorg-x11-server-Xwayland

# Wayland Compositor, Shell & Greeter
hyprland
quickshell
greetd
foot
zsh
starship
polkit-kde
udiskie
udisks2
power-profiles-daemon

# Qt6 Runtime Libraries (No heavy -devel headers needed in Live ISO)
qt6-qtbase
qt6-qtbase-gui
qt6-qtdeclarative
qt6-qtsvg
qt6-qtmultimedia
qt6-qtwayland
poppler-qt6

# Capture, Audio, Networking & Storage Backends
grim
slurp
swappy
wf-recorder
wl-clipboard
cliphist
pulseaudio-utils
wireplumber
pipewire-alsa
pipewire-pulseaudio
bluez
NetworkManager
NetworkManager-wifi
NetworkManager-openvpn
wireguard-tools
brightnessctl
wlsunset
hyprsunset
zip
unzip
p7zip
p7zip-plugins
tar
smartmontools
dosfstools
e2fsprogs
btrfs-progs
ntfsprogs
flatpak
papirus-icon-theme
google-noto-sans-fonts
jetbrains-mono-fonts
%end

# Copy pre-compiled Paradox OS binaries, assets, and /etc/skel payload into the image
%post --nochroot --erroronfail
STAGE="/tmp/paradox-iso-stage"
SYSROOT="$INSTALL_ROOT"

mkdir -p "$SYSROOT/opt/paradox-os" \
         "$SYSROOT/usr/local/bin" \
         "$SYSROOT/usr/local/share/paradox-gate" \
         "$SYSROOT/var/lib/paradox-gate" \
         "$SYSROOT/etc/greetd"

cp -a "$STAGE/opt/paradox-os/." "$SYSROOT/opt/paradox-os/"
cp -a "$STAGE/usr/local/bin/." "$SYSROOT/usr/local/bin/"
cp -a "$STAGE/usr/local/share/paradox-gate/." "$SYSROOT/usr/local/share/paradox-gate/"
cp -a "$STAGE/var/lib/paradox-gate/." "$SYSROOT/var/lib/paradox-gate/"
cp -a "$STAGE/etc/greetd/." "$SYSROOT/etc/greetd/"
cp -a "$STAGE/etc/skel/." "$SYSROOT/etc/skel/"

chmod -R a+rX "$SYSROOT/opt/paradox-os" "$SYSROOT/usr/local/share/paradox-gate" "$SYSROOT/var/lib/paradox-gate"
chmod 755 "$SYSROOT/usr/local/bin/"*
%end

# Configure liveuser, Paradox Gate permissions, and first-boot Realm state
%post --erroronfail
# Ensure greetd can read Realm state and wallpapers at boot
chown -R root:root /opt/paradox-os /usr/local/share/paradox-gate
chown -R root:wheel /var/lib/paradox-gate
chmod 2775 /var/lib/paradox-gate
chmod 664 /var/lib/paradox-gate/*

# Hook into Fedora's livesys boot script so liveuser gets password 'paradox' and writable /var/lib/paradox-gate
cat << 'LIVESYS_EOF' >> /etc/rc.d/init.d/livesys
if id liveuser >/dev/null 2>&1; then
    echo "liveuser:paradox" | chpasswd
    usermod -aG wheel liveuser 2>/dev/null || true
    chown -R liveuser:wheel /var/lib/paradox-gate
    chmod 2775 /var/lib/paradox-gate
    cat << 'DESK_EOF' > /usr/share/applications/install-paradox.desktop
[Desktop Entry]
Name=Install Paradox OS
Comment=Install Paradox OS to Hard Drive (Anaconda Graphical Installer)
Exec=/usr/local/bin/paradox-installer
Icon=org.fedoraproject.AnacondaInstaller
Terminal=false
Type=Application
Categories=System;
StartupWMClass=anaconda
DESK_EOF
    update-desktop-database /usr/share/applications 2>/dev/null || true
fi
LIVESYS_EOF

# Enable Flathub remote by default for Aether & Warp
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo 2>/dev/null || true
%end
