# Start Hyprland after authenticating on the local boot console.
if status is-login; and status is-interactive
    and not set -q WAYLAND_DISPLAY; and not set -q DISPLAY; and not set -q SSH_CONNECTION
    and test "$(tty 2>/dev/null)" = /dev/tty1
    start-hyprland
end
