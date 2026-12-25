#!/bin/bash
# Standalone updater add-on for the BUA KytyPS5 installation (no BUA required)
# install standalone kytyps5: curl -fsSL https://github.com/batocera-unofficial-addons/batocera-unofficial-addons/raw/main/kytyps5/kytyps5.sh
set -u

# Variables
install_dir="/userdata/system/add-ons/kytyps5"
ports_dir="/userdata/roms/ports"

base_url="https://raw.githubusercontent.com/tomghub/kytyps5/main"

is_batocera() {
    if [ -r /etc/os-release ] && grep -qiE '^(ID|NAME)=.*batocera' /etc/os-release; then
        return 0
    fi
    [ -d /userdata/system ] && command -v batocera-es-swissknife >/dev/null 2>&1
}

download() {
    local dst="$1" url="$2" tmp="${1}.tmp.$$"
    if ! wget -q --show-progress -O "$tmp" "$url" || [ ! -s "$tmp" ]; then
        rm -f "$tmp"
        echo "Download failed: $url" >&2
        exit 1
    fi
    mv -f "$tmp" "$dst"
}

#batocera detected?
if ! is_batocera; then
    echo "This script requires Batocera." >&2
    exit 1
fi

#kytyps5 installed?
if [ ! -d "$install_dir" ] || [ ! -x "$install_dir/kyty_emulator" ]; then
    {
        echo "KytyPS5 is not installed in $install_dir. Install KytyPS5 first."
        echo "Run: curl -fsSL https://github.com/batocera-unofficial-addons/batocera-unofficial-addons/raw/main/kytyps5.sh | sh"
    } >&2
    exit 1
fi

# Install updater
download "$install_dir/kyty-updater.sh" "$base_url/extra/kyty-updater.sh"
download "$ports_dir/kytyps5 updater.sh" "$base_url/roms/ports/kytyps5 updater.sh"
chmod +x "$install_dir/kyty-updater.sh" "$ports_dir/kytyps5 updater.sh"

# Remove custom.sh entry and helper files because it is not working without BUA in Batocera 43+
if [ -d /userdata/system/configs/kytyps5 ] || [ -f /usr/share/applications/KytyPS5.desktop ]; then
    printf 'Remove deprecated BUA KytyPS5 f1 launcher entries (yes only if you *dont* want to use BUA launcher)? [y/N] '
    read -r reply </dev/tty
    case "$reply" in
        [yY]|[yY][eE][sS])
            if [ -f /userdata/system/custom.sh ]; then
                sed -i '/\/userdata\/system\/configs\/kytyps5\/restore_desktop_entry\.sh/d' /userdata/system/custom.sh
            fi
            rm -rf /userdata/system/configs/kytyps5 /usr/share/applications/KytyPS5.desktop
            ;;
        *)
            echo "Skipped BUA cleanup."
            ;;
    esac
fi

# Add F1 > Applications entry for Kyty's launcher window
echo "Creating desktop entry..."
desktop_dir="/userdata/system/.local/share/applications"
desktop_file="$desktop_dir/KytyPS5.desktop"
mkdir -p "$desktop_dir"
cat > "$desktop_file" <<DESKTOP
[Desktop Entry]
Version=1.0
Type=Application
Name=KytyPS5
Exec=$install_dir/kyty-launcher.sh
Icon=$install_dir/kytyps5-logo.png
Terminal=false
Categories=Game;batocera.linux;
DESKTOP
chmod +x "$desktop_file"

# Finish
echo "KytyPS5 updater installation complete."
batocera-es-swissknife --restart
