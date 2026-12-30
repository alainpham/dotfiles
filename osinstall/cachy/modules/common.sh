#!/bin/bash
set -euo pipefail

source /etc/profile.d/vars.sh
source /etc/profile.d/sources.sh

#####################
echo setup fastboot in /boot/efi/loader/loader.conf
if command -v bootctl >/dev/null 2>&1 && bootctl is-installed; then
    bootctl set-timeout 1
else
    echo NOT EFI
fi


#####################
echo install essentials

pacman -Syu --noconfirm
pacman -S --needed --noconfirm \
    ncurses \
    gcc make cmake \
    bash-completion \
    tmux \
    micro \
    ncdu \
    htop \
    btop \
    nvtop \
    virt-what \
    wireguard-tools \
    iotop-c \
    wol \
    stow \
    nmap \
    inetutils \
    openssh \
    zip \
    unzip \
    7zip \
    sshfs \
    lshw \
    libva-utils \
    iperf3 \
    cloud-guest-utils \
    bmon \
    jc \
    bc \
    vim \
    bchunk \
    github-cli


systemctl enable --now sshd.service

if command -v ufw >/dev/null 2>&1; then
    ufw disable
fi

#ytdlp
bash /home/$TARGET_USERNAME/dotfiles/osinstall/derivations/yt.sh
