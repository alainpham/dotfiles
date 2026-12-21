#!/bin/bash
set -euo pipefail

source /etc/profile.d/vars.sh
source /etc/profile.d/sources.sh

export APPNAME=estation
export APPIMAGEURL=https://packages.es-de.org/release/${ESDE_VERSION}/ES-DE_x64.AppImage
export APPIMAGEVERSION=${ESDE_VERSION}

bash "/home/$TARGET_USERNAME/dotfiles/osinstall/derivations/common_appimage.sh"
