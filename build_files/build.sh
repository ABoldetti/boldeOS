#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

### Install packages

# Packages can be installed from any enabled yum repo on the image.
# RPMfusion repos are available by default in ublue main images
# List of rpmfusion packages can be found here:
# https://mirrors.rpmfusion.org/mirrorlist?path=free/fedora/updates/43/x86_64/repoview/index.html&protocol=https&redirect=1


packages=(
    # Core Plasma & Session
    plasma-desktop
    plasma-workspace
    plasma-login-manager
    kscreen
    libkscreen
    plasma-nm
    plasma-pa
    plasma-milou
    kf6-krunner

    # KF6 & Qt6 Libraries
    kf6-kitemmodels
    kf6-kirigami
    kf6-kcmutils
    kf6-qqc2-desktop-style
    qt6-qt5compat
    qt6-qtdeclarative
    
    # Wifi Stack
    NetworkManager-wifi
    wpa_supplicant
    wireless-regdb
    plasma-nm
    kf6-kwallet

    # Theming
    plasma-breeze
    breeze-gtk

    # Audio Stack
    pipewire
    pipewire-alsa
    pipewire-pulseaudio
    pipewire-utils
    wireplumber
    alsa-ucm
    alsa-utils
    alsa-sof-firmware

    # Hardware, Power & System
    linux-firmware
    power-profiles-daemon
    upower
    pciutils
    glibc-langpack-en

    # User Applications
    dolphin
    kitty
    firefox
    okular
    vlc
    kde-connect

    # CLI & Dev Tools
    zsh
    git
    flatpak
    toolbox
    fastfetch
)

dnf5 install -y --setopt=install_weak_deps=False "${packages[@]}"

# Use a COPR Example:
rpm --import https://packages.microsoft.com/keys/microsoft.asc
dnf5 install -y https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm

# Add the VS Code repository
cat << 'EOF' > /etc/yum.repos.d/vscode.repo
[code]
name=Visual Studio Code
baseurl=https://packages.microsoft.com/yumrepos/vscode
enabled=1
gpgcheck=1
gpgkey=https://packages.microsoft.com/keys/microsoft.asc
EOF

dnf5 install -y code
dnf5 install -y vlc vlc-plugins-all gstreamer1-plugins-bad-freeworld gstreamer1-plugins-ugly libavcodec-freeworld

rm -f /etc/yum.repos.d/vscode.repo
dnf5 remove -y rpmfusion-free-release

#flatpak setup
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo


#oh my zsh
git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git /usr/share/oh-my-zsh

#make zsh default shell
sed -i 's|^SHELL=.*|SHELL=/usr/bin/zsh|' /etc/default/useradd
# Rebrand OS name for fastfetch, desktop settings, and bootloader entries
sed -i 's|^NAME=.*|NAME="BoldeOS"|' /usr/lib/os-release
sed -i 's|^PRETTY_NAME=.*|PRETTY_NAME="BoldeOS (Fedora Atomic)"|' /usr/lib/os-release
sed -i 's|^DEFAULT_HOSTNAME=.*|DEFAULT_HOSTNAME="boldeos"|' /usr/lib/os-release
sed -i 's|^HOME_URL=.*|HOME_URL="https://github.com/aboldetti/boldeos"|' /usr/lib/os-release

systemctl enable --force plasmalogin
systemctl set-default graphical.target
systemctl enable power-profiles-daemon.service 
systemctl enable bootc-fetch-apply-updates.timer
systemctl --global enable pipewire.socket pipewire-pulse.socket wireplumber.service
   

dnf5 clean all
