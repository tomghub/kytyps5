#!/bin/bash
# Uninstaller for the standalone KytyPS5 updater add-on

set -u

# Variables
install_dir="/userdata/system/add-ons/kytyps5"
ports_dir="/userdata/roms/ports"
desktop_file="/userdata/system/.local/share/applications/KytyPS5.desktop"

# Remove updater files (safe even if KytyPS5 itself is already gone)
rm -f "$install_dir/kyty-updater.sh"
rm -f "$ports_dir/kytyps5 updater.sh"

# Remove F1 > Applications entry for Kyty's launcher window
rm -f "$desktop_file"

# Finish
echo "KytyPS5 updater removal complete."
batocera-es-swissknife --restart
