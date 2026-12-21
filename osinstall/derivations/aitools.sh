#!/bin/bash
# installing dwm with x11
set -euo pipefail

source /etc/profile.d/vars.sh
source /etc/profile.d/sources.sh


# nvm
if [ ! -e "/home/$TARGET_USERNAME/.nvm/nvm.sh" ]; then
    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/master/install.sh | sudo -H -u "$TARGET_USERNAME" bash -c 'export NVM_DIR="${HOME}/.nvm";mkdir -p "${HOME}/.nvm"; exec bash'
else
    echo nvm already installed
fi

# pi in nvm
sudo -H -u "$TARGET_USERNAME" bash -c '
    set -e
    export NVM_DIR="${HOME}/.nvm"
    source "$NVM_DIR/nvm.sh"
    nvm install --lts
    nvm use --lts
    nvm alias default "lts/*"
    if [ ! -e "$(npm prefix -g)/bin/pi" ]; then
        npm install -g --ignore-scripts @earendil-works/pi-coding-agent
    else
        echo pi already installed
    fi
    pi install npm:pi-llama-cpp
    pi install npm:pi-web-access
    pi install npm:pi-playwright
'

if [ ! -e /home/$TARGET_USERNAME/.opencode/bin/opencode ]; then
    curl -fsSL https://opencode.ai/install | sudo -u $TARGET_USERNAME bash
else
    echo opencode already installed
fi

if [ ! -e /home/$TARGET_USERNAME/.local/bin/claude ]; then
    curl -fsSL https://claude.ai/install.sh | sudo -u $TARGET_USERNAME bash
else
    echo claude already installed
fi

if [ ! -e /home/$TARGET_USERNAME/.local/bin/codex ]; then
    curl -fsSL https://chatgpt.com/codex/install.sh | sudo -H -u "$TARGET_USERNAME" env CODEX_NON_INTERACTIVE=1 sh
else
    echo codex already installed
fi


# install uv
if [ ! -e "/home/$TARGET_USERNAME/.local/bin/uv" ]; then
    curl -LsSf https://astral.sh/uv/install.sh | sudo -H -u "$TARGET_USERNAME" sh
else
    echo uv already installed
fi

# install Orca IDE (orca is also the name of the GNOME screen reader)
# https://orca.dev/docs/install
if [ ! -e "/home/$TARGET_USERNAME/.local/bin/orca-ide" ] && [ ! -e /usr/bin/orca-ide ]; then
    sudo -H -u "$TARGET_USERNAME" bash -c '
        set -euo pipefail
        case "$(uname -m)" in
            x86_64) asset=orca-linux.AppImage ;;
            aarch64|arm64) asset=orca-linux-arm64.AppImage ;;
            *) echo "Unsupported architecture for Orca: $(uname -m)" >&2; exit 1 ;;
        esac

        mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications"
        download=$(mktemp "$HOME/.local/bin/.orca-ide.XXXXXX")
        trap '\''rm -f -- "$download"'\'' EXIT
        curl -fL -o "$download" "https://github.com/stablyai/orca/releases/latest/download/$asset"
        chmod 755 "$download"
        mv -f -- "$download" "$HOME/.local/bin/orca-ide"

        cat > "$HOME/.local/share/applications/orca-ide.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Orca IDE
Exec="$HOME/.local/bin/orca-ide" %U
Terminal=false
Categories=Development;IDE;
EOF
    '
else
    echo Orca IDE already installed
fi
