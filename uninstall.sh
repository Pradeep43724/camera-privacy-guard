#!/bin/bash

# Camera Privacy Guard - Uninstaller Script

: "${BIN_DIR:=$HOME/.local/bin}"
: "${DESKTOP_DIR:=$HOME/Desktop}"
: "${APP_DIR:=$HOME/.local/share/applications}"
: "${BLOCK_FILE:=/etc/modprobe.d/camera-privacy-guard.conf}"

echo "🗑️ Uninstalling Camera Privacy Guard..."

# Remove script and icons
rm -f "$BIN_DIR/toggle_camera.sh"
rm -f "$BIN_DIR/camera-enabled.svg"
rm -f "$BIN_DIR/camera-disabled.svg"

# Remove desktop entries
rm -f "$DESKTOP_DIR/Camera_Privacy_Guard.desktop"
rm -f "$APP_DIR/Camera_Privacy_Guard.desktop"

# Re-enable the webcam driver if it was blocked, just in case
if [ -f "$BLOCK_FILE" ] || ! lsmod | grep -q "^uvcvideo"; then
    echo "Re-enabling camera driver uvcvideo..."
    pkexec rm -f "$BLOCK_FILE" && pkexec modprobe uvcvideo
fi

echo "✨ Uninstalled successfully!"
