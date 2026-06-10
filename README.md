# 🛡️ Camera Privacy Guard

A lightweight, system-wide physical webcam killswitch for Linux (GNOME/Ubuntu/Debian-based systems). This tool allows you to disable, enable, and monitor access to your physical webcam driver at the OS kernel level, updating your desktop shortcut and launcher icon dynamically in real-time to reflect the status.

> [!NOTE]
> Unlike software-level blockers that just mute video streams, this utility unloads the kernel-level `uvcvideo` driver module. This completely deletes the hardware device paths (e.g. `/dev/video0`), making it impossible for sandboxed applications, browsers, or malware to query or access your webcam.

---

## ✨ Key Features

* **Kernel-Level Security:** Disables the camera driver completely via `modprobe` instead of just muting it.
* **Dynamic Desktop Shortcut:** The desktop launcher icon and name update instantly when clicked (e.g. changing between a green "Camera: ACTIVE" and red "Camera: BLOCKED" with appropriate custom SVG icons).
* **Real-time Notifications:** Sends instant OS notifications showing the new webcam status.
* **GNOME Application Menu Integration:** Integrates into the applications menu for quick docking and launching.
* **Zero Dependencies:** Pure shell script and SVG icons, requiring zero external libraries.

---

## 🛠️ How It Works Under the Hood

The utility uses native Linux commands to block/unblock the camera:
1. **Status Check:** Runs `lsmod` to scan for the presence of the `uvcvideo` driver.
2. **Block:** Executes `pkexec modprobe -r uvcvideo` to safely unload the webcam driver (requires user confirmation via the Polkit GUI password dialog).
3. **Unblock:** Executes `pkexec modprobe uvcvideo` to reload the webcam driver.
4. **Desktop Updates:** Modifies its own `.desktop` configuration files in `~/Desktop` and `~/.local/share/applications` to change the icon and label based on the driver state.
5. **Desktop Notification:** Uses `notify-send` to provide immediate visual confirmation of the toggle.

---

## 🚀 Installation

Follow these steps to install the utility on your system:

### 1. Clone the Repository
```bash
git clone https://github.com/Pradeep43724/camera-privacy-guard.git
cd camera-privacy-guard
```

### 2. Make Installer Executable
```bash
chmod +x install.sh uninstall.sh
```

### 3. Run the Installer
```bash
./install.sh
```

Once installed, you can double-click **Camera Privacy Guard** on your Desktop or launch it directly from your GNOME Applications Menu!

---

## 🗑️ Uninstallation

If you wish to remove the utility and restore your webcam driver, run:
```bash
./uninstall.sh
```

---

## 🛡️ License

Distributed under the MIT License. See `LICENSE` for details.
