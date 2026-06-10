#!/bin/bash

# Camera Privacy Guard - Installer Script

BIN_DIR="$HOME/.local/bin"
DESKTOP_DIR="$HOME/Desktop"
APP_DIR="$HOME/.local/share/applications"

echo "🛡️ Installing Camera Privacy Guard..."

# Ensure target directories exist
mkdir -p "$BIN_DIR"
mkdir -p "$APP_DIR"
mkdir -p "$DESKTOP_DIR"

# Copy icons and toggle script
cp icons/camera-enabled.svg "$BIN_DIR/"
cp icons/camera-disabled.svg "$BIN_DIR/"
cp src/toggle_camera.sh "$BIN_DIR/"
chmod +x "$BIN_DIR/toggle_camera.sh"

# Create/Update Desktop Entry
cat <<EOF > "$DESKTOP_DIR/Camera_Privacy_Guard.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=Camera: ACTIVE
Comment=Secure Webcam Killswitch
Exec=$BIN_DIR/toggle_camera.sh
Icon=$BIN_DIR/camera-enabled.svg
Terminal=false
Categories=Utility;Security;
EOF

chmod +x "$DESKTOP_DIR/Camera_Privacy_Guard.desktop"

# Also copy to GNOME application menu for easy access/docking
cp "$DESKTOP_DIR/Camera_Privacy_Guard.desktop" "$APP_DIR/"

# Detect initial state and update the desktop/menu file
if lsmod | grep -q "^uvcvideo"; then
    echo "Camera is currently ACTIVE."
else
    echo "Camera is currently BLOCKED."
    # Update to blocked state
    sed -i 's/^Name=.*/Name=Camera: BLOCKED/' "$DESKTOP_DIR/Camera_Privacy_Guard.desktop"
    sed -i "s|^Icon=.*|Icon=$BIN_DIR/camera-disabled.svg|" "$DESKTOP_DIR/Camera_Privacy_Guard.desktop"
    sed -i 's/^Name=.*/Name=Camera: BLOCKED/' "$APP_DIR/Camera_Privacy_Guard.desktop"
    sed -i "s|^Icon=.*|Icon=$BIN_DIR/camera-disabled.svg|" "$APP_DIR/Camera_Privacy_Guard.desktop"
fi

echo "🎉 Installation complete!"
echo "You can now run 'Camera Privacy Guard' from your Desktop or Applications menu."
