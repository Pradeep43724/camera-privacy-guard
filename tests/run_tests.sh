#!/bin/bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_ROOT=""

cleanup() {
    if [ -n "$TMP_ROOT" ] && [ -d "$TMP_ROOT" ]; then
        rm -rf "$TMP_ROOT"
    fi
}
trap cleanup EXIT

fail() {
    echo "FAIL: $*" >&2
    exit 1
}

assert_file_exists() {
    [ -f "$1" ] || fail "Expected file to exist: $1"
}

assert_file_missing() {
    [ ! -e "$1" ] || fail "Expected path to be absent: $1"
}

assert_executable() {
    [ -x "$1" ] || fail "Expected executable file: $1"
}

assert_contains() {
    local file="$1"
    local expected="$2"
    grep -Fq -- "$expected" "$file" || fail "Expected '$file' to contain: $expected"
}

assert_log_contains() {
    local file="$1"
    local expected="$2"
    grep -Fq -- "$expected" "$file" || fail "Expected log '$file' to contain: $expected"
}

new_case() {
    TMP_ROOT="$(mktemp -d)"
    export HOME="$TMP_ROOT/home"
    export BIN_DIR="$HOME/.local/bin"
    export DESKTOP_DIR="$HOME/Desktop"
    export APP_DIR="$HOME/.local/share/applications"
    export BLOCK_FILE="$TMP_ROOT/camera-privacy-guard.conf"
    export PKEXEC_LOG="$TMP_ROOT/pkexec.log"
    export MODPROBE_LOG="$TMP_ROOT/modprobe.log"
    export NOTIFY_LOG="$TMP_ROOT/notify.log"

    mkdir -p "$HOME" "$TMP_ROOT/fake-bin"
    : > "$PKEXEC_LOG"
    : > "$MODPROBE_LOG"
    : > "$NOTIFY_LOG"

    cat > "$TMP_ROOT/fake-bin/lsmod" <<'MOCK'
#!/bin/bash
if [ "${CAMERA_LOADED:-0}" = "1" ]; then
    echo "uvcvideo 12345 0"
fi
MOCK

    cat > "$TMP_ROOT/fake-bin/pkexec" <<'MOCK'
#!/bin/bash
printf '%s\n' "$*" >> "$PKEXEC_LOG"
exec "$@"
MOCK

    cat > "$TMP_ROOT/fake-bin/modprobe" <<'MOCK'
#!/bin/bash
printf '%s\n' "$*" >> "$MODPROBE_LOG"
MOCK

    cat > "$TMP_ROOT/fake-bin/notify-send" <<'MOCK'
#!/bin/bash
printf '%s\n' "$*" >> "$NOTIFY_LOG"
MOCK

    chmod +x "$TMP_ROOT/fake-bin/lsmod" \
        "$TMP_ROOT/fake-bin/pkexec" \
        "$TMP_ROOT/fake-bin/modprobe" \
        "$TMP_ROOT/fake-bin/notify-send"

    export PATH="$TMP_ROOT/fake-bin:$ORIGINAL_PATH"
}

finish_case() {
    cleanup
    TMP_ROOT=""
}

test_syntax() {
    bash -n "$ROOT_DIR/install.sh"
    bash -n "$ROOT_DIR/src/toggle_camera.sh"
    bash -n "$ROOT_DIR/uninstall.sh"
}

test_install_active_state() {
    new_case
    CAMERA_LOADED=1 bash "$ROOT_DIR/install.sh" >/dev/null

    assert_file_exists "$BIN_DIR/toggle_camera.sh"
    assert_file_exists "$BIN_DIR/camera-enabled.svg"
    assert_file_exists "$BIN_DIR/camera-disabled.svg"
    assert_executable "$BIN_DIR/toggle_camera.sh"
    assert_executable "$DESKTOP_DIR/Camera_Privacy_Guard.desktop"
    assert_contains "$DESKTOP_DIR/Camera_Privacy_Guard.desktop" "Name=Camera: ACTIVE"
    assert_contains "$APP_DIR/Camera_Privacy_Guard.desktop" "Icon=$BIN_DIR/camera-enabled.svg"
    assert_file_missing "$BLOCK_FILE"

    finish_case
}

test_install_blocked_state_becomes_persistent() {
    new_case
    CAMERA_LOADED=0 bash "$ROOT_DIR/install.sh" >/dev/null

    assert_file_exists "$BLOCK_FILE"
    assert_contains "$BLOCK_FILE" "blacklist uvcvideo"
    assert_contains "$BLOCK_FILE" "install uvcvideo /bin/false"
    assert_contains "$DESKTOP_DIR/Camera_Privacy_Guard.desktop" "Name=Camera: BLOCKED"
    assert_contains "$APP_DIR/Camera_Privacy_Guard.desktop" "Icon=$BIN_DIR/camera-disabled.svg"
    assert_log_contains "$PKEXEC_LOG" "tee $BLOCK_FILE"

    finish_case
}

test_toggle_blocks_loaded_camera() {
    new_case
    mkdir -p "$HOME/Desktop" "$HOME/.local/share/applications" "$HOME/.local/bin"
    cp "$ROOT_DIR/icons/camera-enabled.svg" "$HOME/.local/bin/"
    cp "$ROOT_DIR/icons/camera-disabled.svg" "$HOME/.local/bin/"
    cat > "$DESKTOP_DIR/Camera_Privacy_Guard.desktop" <<EOF
[Desktop Entry]
Name=Camera: ACTIVE
Icon=$HOME/.local/bin/camera-enabled.svg
EOF
    cp "$DESKTOP_DIR/Camera_Privacy_Guard.desktop" "$APP_DIR/"

    CAMERA_LOADED=1 bash "$ROOT_DIR/src/toggle_camera.sh"

    assert_file_exists "$BLOCK_FILE"
    assert_contains "$BLOCK_FILE" "blacklist uvcvideo"
    assert_contains "$DESKTOP_DIR/Camera_Privacy_Guard.desktop" "Name=Camera: BLOCKED"
    assert_contains "$APP_DIR/Camera_Privacy_Guard.desktop" "Icon=$HOME/.local/bin/camera-disabled.svg"
    assert_log_contains "$MODPROBE_LOG" "-r uvcvideo"
    assert_log_contains "$NOTIFY_LOG" "Webcam has been BLOCKED and will stay blocked after restart."

    finish_case
}

test_toggle_activates_blocked_camera() {
    new_case
    mkdir -p "$HOME/Desktop" "$HOME/.local/share/applications" "$HOME/.local/bin"
    cp "$ROOT_DIR/icons/camera-enabled.svg" "$HOME/.local/bin/"
    cp "$ROOT_DIR/icons/camera-disabled.svg" "$HOME/.local/bin/"
    printf '%s\n%s\n' "blacklist uvcvideo" "install uvcvideo /bin/false" > "$BLOCK_FILE"
    cat > "$DESKTOP_DIR/Camera_Privacy_Guard.desktop" <<EOF
[Desktop Entry]
Name=Camera: BLOCKED
Icon=$HOME/.local/bin/camera-disabled.svg
EOF
    cp "$DESKTOP_DIR/Camera_Privacy_Guard.desktop" "$APP_DIR/"

    CAMERA_LOADED=0 bash "$ROOT_DIR/src/toggle_camera.sh"

    assert_file_missing "$BLOCK_FILE"
    assert_contains "$DESKTOP_DIR/Camera_Privacy_Guard.desktop" "Name=Camera: ACTIVE"
    assert_contains "$APP_DIR/Camera_Privacy_Guard.desktop" "Icon=$HOME/.local/bin/camera-enabled.svg"
    assert_log_contains "$MODPROBE_LOG" "uvcvideo"
    assert_log_contains "$NOTIFY_LOG" "Webcam has been ACTIVATED."

    finish_case
}

test_uninstall_removes_files_and_reenables_camera() {
    new_case
    mkdir -p "$BIN_DIR" "$DESKTOP_DIR" "$APP_DIR"
    touch "$BIN_DIR/toggle_camera.sh" \
        "$BIN_DIR/camera-enabled.svg" \
        "$BIN_DIR/camera-disabled.svg" \
        "$DESKTOP_DIR/Camera_Privacy_Guard.desktop" \
        "$APP_DIR/Camera_Privacy_Guard.desktop"
    printf '%s\n%s\n' "blacklist uvcvideo" "install uvcvideo /bin/false" > "$BLOCK_FILE"

    CAMERA_LOADED=0 bash "$ROOT_DIR/uninstall.sh" >/dev/null

    assert_file_missing "$BIN_DIR/toggle_camera.sh"
    assert_file_missing "$BIN_DIR/camera-enabled.svg"
    assert_file_missing "$BIN_DIR/camera-disabled.svg"
    assert_file_missing "$DESKTOP_DIR/Camera_Privacy_Guard.desktop"
    assert_file_missing "$APP_DIR/Camera_Privacy_Guard.desktop"
    assert_file_missing "$BLOCK_FILE"
    assert_log_contains "$MODPROBE_LOG" "uvcvideo"

    finish_case
}

ORIGINAL_PATH="$PATH"

test_syntax
test_install_active_state
test_install_blocked_state_becomes_persistent
test_toggle_blocks_loaded_camera
test_toggle_activates_blocked_camera
test_uninstall_removes_files_and_reenables_camera

echo "All tests passed."
