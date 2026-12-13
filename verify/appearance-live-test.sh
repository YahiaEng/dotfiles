#!/usr/bin/env bash
# Run the shipped shell on an isolated Wayland seat at 100% and 125%.
# Requires Sway, Quickshell, the Luciole portal, Qt6Quick headers, grim and wtype.
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
if [[ ${1:-} != --inside ]]; then
    out=$(realpath -m "${1:-${XDG_CACHE_HOME:-$HOME/.cache}/atlas-appearance-test/$(date +%Y%m%d-%H%M%S)}")
    mkdir -p "$out"
    exec dbus-run-session -- "$0" --inside "$out"
fi
out=$2
if [[ -n "${SWAY:-}" ]]; then export PATH="$(dirname -- "$SWAY"):$PATH"; fi
tmp=$(mktemp -d /tmp/atlas-font.XXXXXXXX)
pids=()
cleanup() {
    if (( ${#pids[@]} )); then
        kill "${pids[@]}" 2>/dev/null || true
        wait 2>/dev/null || true
    fi
    rm -rf -- "$tmp" 2>/dev/null || true
}
trap cleanup EXIT
export HOME="$tmp/home" XDG_RUNTIME_DIR="$tmp/run"
export XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share"
export XDG_STATE_HOME="$HOME/.local/state" XDG_CACHE_HOME="$HOME/.cache"
export DBUS_SYSTEM_BUS_ADDRESS="unix:path=$tmp/no-system"
export PIPEWIRE_RUNTIME_DIR="$XDG_RUNTIME_DIR" PULSE_SERVER="unix:$XDG_RUNTIME_DIR/pulse/native"
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=1
export LIBGL_ALWAYS_SOFTWARE=1 QT_QPA_PLATFORM=wayland QT_QPA_PLATFORMTHEME=gtk3
export XDG_CURRENT_DESKTOP=sway XDG_SESSION_TYPE=wayland THEME_APPLY_QUIET=1
unset WAYLAND_DISPLAY DISPLAY NIRI_SOCKET UMBRIEL_SOCKET MANGO_INSTANCE_SIGNATURE HYPRLAND_INSTANCE_SIGNATURE
mkdir -m 700 -p "$XDG_RUNTIME_DIR" "$XDG_CONFIG_HOME/xdg-desktop-portal" "$HOME/Pictures/Wallpapers" "$HOME/Appearance Files"
stow --dir="$repo" --target="$HOME" --no-folding quickshell matugen theme-engine wallpapers hypr
ln -s "$repo/fish/.config/starship_base.toml" "$XDG_CONFIG_HOME/starship_base.toml"
cat > "$XDG_CONFIG_HOME/xdg-desktop-portal/portals.conf" <<'PORTAL'
[preferred]
default=gtk
org.freedesktop.impl.portal.FileChooser=luciole
PORTAL
cat > "$tmp/sway.conf" <<'SWAY'
xwayland disable
default_border none
output HEADLESS-1 mode 1600x1050@60Hz
for_window [app_id="org.quickshell|dev.noctalia.luciole-chooser"] floating enable, border none
bindsym Mod4+comma exec qs ipc call settings toggle
bindsym Mod4+Shift+space exec qs ipc call launcher toggleMenu
SWAY
g++ -std=c++17 -O2 -fPIC -shared "$repo/verify/appearance-font-probe.cpp" \
    $(pkg-config --cflags --libs Qt6Quick) -o "$tmp/probe.so"
apply="$XDG_CONFIG_HOME/theme-engine/theme-apply"
"$apply" catppuccin > "$out/theme.log" 2>&1
"${SWAY:-sway}" -c "$tmp/sway.conf" > "$out/sway.log" 2>&1 & pids+=($!)
for ((i=0; i<100; ++i)); do
    shopt -s nullglob
    sockets=("$XDG_RUNTIME_DIR"/wayland-*)
    ipc=("$XDG_RUNTIME_DIR"/sway-ipc.*.sock)
    [[ -S ${sockets[0]:-} && -S ${ipc[0]:-} ]] && break
    sleep .05
done
export WAYLAND_DISPLAY="${sockets[0]##*/}" SWAYSOCK="${ipc[0]}"
dbus-update-activation-environment HOME PATH XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME XDG_CACHE_HOME \
    XDG_RUNTIME_DIR XDG_CURRENT_DESKTOP XDG_SESSION_TYPE WAYLAND_DISPLAY DBUS_SYSTEM_BUS_ADDRESS
env LD_PRELOAD="$tmp/probe.so" qs --no-color > "$out/shell.log" 2>&1 &
shell=$!
pids+=("$shell")
for ((i=0; i<100; ++i)); do
    qs ipc show > "$out/ipc.log" 2>/dev/null && break
    sleep .05
done
test -s "$out/ipc.log"

PYTHONPATH="$repo/hypr/.config/hypr/scripts/tests" PYTHONDONTWRITEBYTECODE=1 python3 - > "$out/keyboard.log" 2>&1 <<'PYKEY' &
import os
import socket
from pathlib import Path
from atlas_test_keyboard import Keyboard
runtime = Path(os.environ["XDG_RUNTIME_DIR"])
seat = Keyboard(runtime / os.environ["WAYLAND_DISPLAY"])
seat.keys.update(F=33, Left=105)
connection = socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM)
connection.bind(str(runtime / "appearance-keys"))
while True:
    seat.chord(connection.recv(100).decode())
PYKEY
pids+=($!)
for ((i=0; i<50; ++i)); do
    [[ -S "$XDG_RUNTIME_DIR/appearance-keys" ]] && break
    sleep .05
done
key() {
    python3 - "$1" <<'PYSEND'
import os, socket, sys
from pathlib import Path
with socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM) as connection:
    connection.sendto(sys.argv[1].encode(), str(Path(os.environ["XDG_RUNTIME_DIR"]) / "appearance-keys"))
PYSEND
    sleep .4
}
capture() {
    local name=$1 prior
    prior=$(wc -l < "$out/shell.log")
    kill -USR1 "$shell"
    for ((j=0; j<40; ++j)); do
        if tail -n "+$((prior+1))" "$out/shell.log" | grep -Fx "FONT END" >/dev/null; then break; fi
        sleep .05
    done
    tail -n "+$((prior+1))" "$out/shell.log" | sed -n 's/^FONT {/{/p' > "$out/$name.jsonl"
    test -s "$out/$name.jsonl"
    if [[ ${style:-} == home-computer ]] &&
       jq -es --arg family "$ui" 'any(.[]; .family == $family)' "$out/$name.jsonl" >/dev/null; then
        printf 'Home Computer app font %s leaked into %s\n' "$ui" "$name" >&2
        return 1
    fi
    grim "$out/$name.png"
}
expect_face() {
    local sample=$1 label=$2 family=$3
    if ! jq -es --arg label "$label" --arg family "$family" \
        'any(.[]; ((.text + .placeholder) | test($label)) and .family == $family)' \
        "$out/$sample.jsonl" >/dev/null; then
        printf 'Expected resolved font %s for %s in %s\n' "$family" "$label" "$sample" >&2
        return 1
    fi
}
file_app_pid() {
    swaymsg -t get_tree | jq -r --arg app "$1" '[.. | objects | select(.app_id? == $app) | .pid][0] // empty'
}
wait_for_app() {
    local pid
    for ((i=0; i<100; ++i)); do
        pid=$(file_app_pid "$1")
        if [[ -n "$pid" ]]; then printf '%s\n' "$pid"; return; fi
        sleep .05
    done
    printf 'Missing file application %s\n' "$1" >&2
    return 1
}
open_settings() {
    local query='any(.. | objects; .app_id? == "org.quickshell" and ((.name // "") | startswith("Settings")))'
    if swaymsg -t get_tree | jq -e "$query" >/dev/null; then return; fi
    key Super+Comma
    for ((i=0; i<50; ++i)); do
        if swaymsg -t get_tree | jq -e "$query" >/dev/null; then return; fi
        sleep .08
    done
    printf 'Settings did not open through Super+Comma\n' >&2
    return 1
}

close_launcher() {
    key Escape
    for ((i=0; i<50; ++i)); do
        [[ -z "$(qs ipc call launcher status)" ]] && return
        sleep .08
    done
    printf 'Launcher did not close with Escape\n' >&2
    return 1
}

touch "$HOME/Appearance Files/Review.txt"
launch_file_apps() {
    if [[ -z "$(file_app_pid dev.noctalia.luciole)" ]]; then
        luciole "$HOME/Appearance Files" >> "$out/luciole.log" 2>&1 & pids+=($!)
    fi
    browser=$(wait_for_app dev.noctalia.luciole)
    if [[ -z "$(file_app_pid dev.noctalia.luciole-chooser)" ]]; then
        python3 "$XDG_CONFIG_HOME/hypr/scripts/portal-file-chooser.py" "Atlas appearance chooser" "$HOME/Appearance Files" "Files" '*' \
            >> "$out/file-chooser.log" 2>&1 & pids+=($!)
    fi
    chooser=$(wait_for_app dev.noctalia.luciole-chooser)
}
swaymsg workspace 2 >/dev/null
launch_file_apps
swaymsg workspace 1 >/dev/null
open_settings
for style in atlas home-computer pixel-quest windows macos paper; do
    "$apply" --desktop "$style" >> "$out/theme.log" 2>&1
    open_settings
    profile="$XDG_STATE_HOME/theme/appearance.json"
    ui=$(jq -er .profile.fonts.ui "$profile")
    body=$(jq -er .profile.fonts.body "$profile")
    heading=$(jq -er .profile.fonts.heading "$profile")
    readout=$(jq -er .profile.fonts.readout "$profile")
    if [[ $style == home-computer ]]; then
        test "$body" = CozetteVector
        test "$ui" = "Noto Sans"
    fi
    for scale in 1 1.25; do
        swaymsg output HEADLESS-1 scale "$scale" >/dev/null
        sleep .55
        capture "$style-$scale-settings"
        expect_face "$style-$scale-settings" '^Interface font$' "$body"
        expect_face "$style-$scale-settings" '^Wallpaper$' "$body"
        expect_face "$style-$scale-settings" '^Appearance$' "$heading"
        expect_face "$style-$scale-settings" '^Search settings$' "$body"
    done
    swaymsg workspace 2 >/dev/null
    launch_file_apps
    font_file=$(realpath -e "$(fc-match -f '%{file}' "$ui")")
    for app in "$browser" "$chooser"; do
        for ((i=0; i<40; ++i)); do
            grep -Fq "$font_file" "/proc/$app/maps" && break
            sleep .05
        done
        grep -F "$font_file" "/proc/$app/maps" >> "$out/luciole-fonts.log"
    done
    capture "$style-file-apps"
    swaymsg workspace 1 >/dev/null
    key Escape
    capture "$style-bar"
    case "$style" in
        windows|macos) clock_family=$body ;;
        *) clock_family=$readout ;;
    esac
    expect_face "$style-bar" '[0-9]{2}:[0-9]{2}$' "$clock_family"
    if [[ $style == home-computer ]]; then
        expect_face "$style-bar" '^No pinned tools$' "$body"
    fi
    if [[ $style == atlas || $style == pixel-quest ]]; then
        qs ipc call popout open clock >/dev/null
        sleep .45
        capture "$style-clock-popout"
        expect_face "$style-clock-popout" '^[[:alpha:]]+ [0-9]{4}$' "$heading"
        qs ipc call popout close >/dev/null
    fi
    key Super+Shift+Space
    sleep .5
    capture "$style-launcher"
    expect_face "$style-launcher" '(?i)apps|applications|capture|tools|spotlight search' "$body"
    close_launcher
    qs ipc call launcher open apps >/dev/null
    sleep .65
    capture "$style-app-search"
    expect_face "$style-app-search" '^Search\.\.\.$|^Spotlight Search$' "$body"
    close_launcher
    sleep .4
    qs ipc call panel toggle audio >/dev/null
    sleep .5
    capture "$style-audio"
    expect_face "$style-audio" 'Audio|Volume|Output|Sound' "$body"
    qs ipc call panel toggle audio >/dev/null
    sleep .4
    notify-send -a "Appearance test" -t 1800 "Font probe" "The notification body follows its desktop."
    sleep .3
    capture "$style-notification"
    expect_face "$style-notification" 'The notification body follows' "$body"
    expect_face "$style-notification" '^Font probe$' "$heading"
    qs ipc call notifs toggleCentre >/dev/null
    sleep .55
    capture "$style-inbox"
    expect_face "$style-inbox" '^Font probe$' "$body"
    qs ipc call notifs toggleCentre >/dev/null
    qs ipc call lock lock
    sleep .6
    capture "$style-lock"
    expect_face "$style-lock" '^[0-9]{1,2}:?$' "$readout"
    qs ipc call lock unlock
    for ((i=0; i<50; ++i)); do
        [[ "$(qs ipc call lock isLocked)" == false ]] && break
        sleep .08
    done
    test "$(qs ipc call lock isLocked)" = false
    open_settings
done
swaymsg '[app_id="org.quickshell"] resize set width 560 px height 580 px' >/dev/null
sleep .45
key Ctrl+F
sleep .25
wtype cursor
sleep .3
capture paper-compact-search
expect_face paper-compact-search '^Cursor style$' "Liberation Sans"
key Return
sleep .4
capture paper-compact-result
key Alt+Left
sleep .4
capture paper-compact-back
expect_face paper-compact-back '^Cursor style$' "Liberation Sans"
key Ctrl+F
wtype "paper stock"
sleep .3
key Return
key Return
capture paper-dropdown
expect_face paper-dropdown '^Ink$' "Liberation Sans"
echo "Appearance regression passed. Captures and live font measurements are in $out."
