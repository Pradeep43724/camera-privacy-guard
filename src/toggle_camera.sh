#!/bin/bash

# Path to the desktop files and icons
: "${DESKTOP_FILE:=$HOME/Desktop/Camera_Privacy_Guard.desktop}"
: "${APP_FILE:=$HOME/.local/share/applications/Camera_Privacy_Guard.desktop}"
: "${ENABLED_ICON:=$HOME/.local/bin/camera-enabled.svg}"
: "${DISABLED_ICON:=$HOME/.local/bin/camera-disabled.svg}"
: "${BLOCK_FILE:=/etc/modprobe.d/camera-privacy-guard.conf}"

write_block_rule() {
    printf '%s\n%s\n' 'blacklist uvcvideo' 'install uvcvideo /bin/false' | pkexec tee "$BLOCK_FILE" >/dev/null
}

remove_block_rule() {
    pkexec rm -f "$BLOCK_FILE"
}

# Function to send notification
notify() {
    local title="$1"
    local message="$2"
    local icon="$3"
    notify-send -h string:x-canonical-private-synchronous:camera-guard -i "$icon" "$title" "$message"
}

# Update desktop files state
update_desktop_files() {
    local name="$1"
    local icon="$2"
    
    for file in "$DESKTOP_FILE" "$APP_FILE"; do
        if [ -f "$file" ]; then
            sed -i "s/^Name=.*/Name=$name/" "$file"
            sed -i "s|^Icon=.*|Icon=$icon|" "$file"
            touch "$file"
            chmod +x "$file"
        fi
    done
}

# Check current status
if lsmod | grep -q "^uvcvideo"; then
    # Module is loaded, so unload it and prevent it from loading after reboot.
    if write_block_rule && pkexec modprobe -r uvcvideo; then
        update_desktop_files "Camera: BLOCKED" "$DISABLED_ICON"
        notify "Camera Guard" "Webcam has been BLOCKED and will stay blocked after restart." "$DISABLED_ICON"
    else
        notify "Camera Guard" "Authorization failed. Camera remains ACTIVE." "$ENABLED_ICON"
    fi
else
    # Module is not loaded, so allow it again and reload it.
    if remove_block_rule && pkexec modprobe uvcvideo; then
        update_desktop_files "Camera: ACTIVE" "$ENABLED_ICON"
        notify "Camera Guard" "Webcam has been ACTIVATED." "$ENABLED_ICON"
    else
        notify "Camera Guard" "Authorization failed. Camera remains BLOCKED." "$DISABLED_ICON"
    fi
fi
