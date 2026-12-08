# Paradox OS — Fedora 45 Kickstart Profile
# Disk partitioning and user creation remain interactive for bare-metal safety.
graphical
keyboard --vckeymap=us --xlayouts='us'
lang en_US.UTF-8
timezone Asia/Kolkata --utc
network --bootproto=dhcp --activate
services --enabled="NetworkManager,sshd"

%packages
@^minimal-environment
git
curl
dnf-plugins-core
NetworkManager-wifi
iwlwifi-mvm-firmware
%end

%post --log=/root/paradox-ks-post.log
git clone https://github.com/pahulveer/Paradox-OS.git /etc/skel/Paradox-OS
chmod +x /etc/skel/Paradox-OS/install.sh /etc/skel/Paradox-OS/link.sh
%end
