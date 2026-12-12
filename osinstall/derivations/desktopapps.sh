#!/bin/bash
set -euo pipefail

flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
sudo -u "$TARGET_USERNAME" flatpak override --user --filesystem=home
flatpak install -y flathub org.filezillaproject.Filezilla
flatpak install -y flathub com.github.tchx84.Flatseal
flatpak install -y flathub org.gnome.Loupe
flatpak install -y flathub org.kde.haruna
flatpak install -y flathub io.mpv.Mpv
flatpak install -y flathub org.videolan.VLC
flatpak install -y flathub dev.lizardbyte.app.Sunshine
flatpak install -y flathub com.moonlight_stream.Moonlight
flatpak install -y flathub org.mozilla.firefox
flatpak install -y flathub com.google.Chrome
