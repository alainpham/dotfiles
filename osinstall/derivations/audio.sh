#!/bin/bash
# installing dwm with x11
set -euo pipefail

source /etc/profile.d/vars.sh
source /etc/profile.d/sources.sh

rm -rf /home/$TARGET_USERNAME/audio
mkdir -p /home/$TARGET_USERNAME/audio
cd /home/$TARGET_USERNAME/audio
git clone https://github.com/alainpham/tuimix.git

cd /home/$TARGET_USERNAME/audio/tuimix && make clean install

chown -R $TARGET_USERNAME:$TARGET_USERNAME /home/$TARGET_USERNAME/audio
