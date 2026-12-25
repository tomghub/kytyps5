# Variables
install_dir="/userdata/system/add-ons/kytyps5"
work_dir="/userdata/system/.kytyps5-install-tmp"
releases_api="https://api.github.com/repos/KytyPS5/KytyPS5/releases?per_page=15"
state_file="$install_dir/.installed_id"

# Find the latest official Linux build, unless one was given
kyty_url="${KYTY_URL:-}"
digest=""
if [ -z "$kyty_url" ]; then
    echo "Fetching latest KytyPS5 release..."
    info=$(curl -fsSL "$releases_api" | python3 -c '
import json, sys
for rel in json.load(sys.stdin):
    for a in rel.get("assets", []):
        if a["name"].endswith("Linux-x86_64.tar.gz"):
            print(a["browser_download_url"], a.get("digest") or "")
            sys.exit(0)
')
    [ -n "$info" ] || fail "Failed to find a KytyPS5 Linux x86_64 build in the latest releases."
    kyty_url=${info%% *}
    digest=${info#* }
    [ "$digest" = "$info" ] && digest=""
fi

# Skip download if already installed (after digest/URL are known)
release_id="${digest:-$kyty_url}"
if [ -x "$install_dir/kyty_emulator" ] && [ -f "$state_file" ] && [ "$(cat "$state_file")" = "$release_id" ]; then
    echo "KytyPS5 is already up to date."
    sleep 5
    exit 0
fi

# Download and verify
rm -rf "$work_dir"
mkdir -p "$work_dir/extract"
echo "Downloading KytyPS5..."
wget -q --show-progress -O "$work_dir/kyty.tar.gz" "$kyty_url" || fail "Failed to download KytyPS5."

if [ -n "$digest" ]; then
    expected=${digest#sha256:}
    actual=$(sha256sum "$work_dir/kyty.tar.gz" | cut -d' ' -f1)
    [ "$expected" = "$actual" ] || fail "Checksum mismatch (expected $expected, got $actual). Not installing."
    echo "Checksum OK."
fi

# Extract. Copying over an existing install keeps anything Kyty saved there.
echo "Extracting..."
tar -xzf "$work_dir/kyty.tar.gz" -C "$work_dir/extract" || fail "Failed to extract KytyPS5."
emulator=$(find "$work_dir/extract" -name kyty_emulator -type f | head -n1)
[ -n "$emulator" ] || fail "kyty_emulator not found in the download."
mkdir -p "$install_dir"
cp -a "$(dirname "$emulator")"/. "$install_dir"/ || fail "Failed to copy KytyPS5 to $install_dir."
rm -rf "$work_dir"
chmod +x "$install_dir/kyty_emulator"
[ -f "$install_dir/kyty_launcher" ] && chmod +x "$install_dir/kyty_launcher"

# Record installed release identifier
printf '%s\n' "$release_id" > "$state_file"
