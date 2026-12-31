#!/usr/bin/env bash
# Exercise launcher locking, log rotation and recovery without a desktop or Windows.
set -euo pipefail
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
export HOME="$work" XDG_CONFIG_HOME="$work/config" XDG_RUNTIME_DIR="$work/run"
mkdir -p "$HOME/.local/bin" "$XDG_RUNTIME_DIR"
export PATH="$HOME/.local/bin:$PATH"
cd "$work"

# Stub both hosts. Keep the real viewer child, wait, switch lock and retry loop.
sed -e '/^windows_action() {/,/^}/c\windows_action() { fake-windows "$@"; }' \
    -e '/^start_weaselwayd() {/,/^}/c\start_weaselwayd() { :; }' \
    -e '/^sync_wallpaper() {/,/^}/c\sync_wallpaper() { :; }' \
    -e '/^apply_layout() {/,/^}/c\apply_layout() { :; }' \
    "$repo/wsl/launch-desktop" > launch-desktop
: > ensure-audio-rt.py
printf '#!/bin/sh\necho wsl\n' > .local/bin/systemd-detect-virt
printf '#!/bin/sh\nexit 0\n' > .local/bin/systemctl
cat > .local/bin/fake-windows <<'SH'
#!/bin/bash
case "$1" in
    show|toggle) exit 3 ;;
    layout) echo 'DISPLAY1 0 0 1920 1200 100 160 test' ;;
    arrange) echo 100 ;;
    watch) sleep .2 ;;
    *) exit 1 ;;
esac
SH
cat > .local/bin/ww-start-viewer <<'SH'
#!/bin/bash
echo start >> starts
if [[ "$scenario" == loop ]]; then exit 147; fi
if [[ $(wc -l < starts) == 1 ]]; then
    case "$scenario" in
        exception) echo '[exception] sdl->handleEvent' ;;
        crash) exit 5 ;;
        clean) exit 0 ;;
        handover)
            (flock 8; touch locked; sleep 1) 8>run/arch-hyprland-viewer-switch.lock >/dev/null 2>&1 &
            until test -f locked; do sleep .01; done
            exit 147 ;;
    esac
fi
echo ERRCONNECT_CONNECT_CANCELLED
exit 1
SH
chmod +x .local/bin/*
log=run/arch-hyprland-viewer.log
check() {
    : > starts
    local status=0
    scenario="$1" timeout 12 bash launch-desktop || status=$?
    [[ "$status" == "$2" && "$(wc -l < starts)" == "$3" ]] || {
        echo "FAIL $1: status $status, $(wc -l < starts) launches" >&2
        exit 1
    }
    echo "PASS $1"
}
check clean 0 1
check cancel 0 1
check exception 0 2
grep -q '\[exception\]' "$log.1"
check crash 0 2
grep -q 'Viewer status 5' "$log.1"
check loop 1 3
grep -q 'attempt 2' "$log.1"
check handover 0 1
