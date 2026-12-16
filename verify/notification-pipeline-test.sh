#!/usr/bin/env bash
# Exercise the production shell and Codex hook on a disposable Wayland session.
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
if [[ ${1:-} != --inside ]]; then
    capture="${1:-${XDG_CACHE_HOME:-$HOME/.cache}/atlas-notification-test/$(date +%Y%m%d-%H%M%S)}"
    mkdir -p "$capture"
    exec dbus-run-session -- "$0" --inside "$(realpath "$capture")"
fi
capture=$2
tmp=$(mktemp -d)
pids=()
cleanup() {
    local exit_code=$?
    if (( exit_code != 0 )) && [[ -f "$XDG_STATE_HOME/quickshell/notifications.json" ]]; then
        cp "$XDG_STATE_HOME/quickshell/notifications.json" "$capture/failure-history.json"
        qs ipc call notifs historyCount >"$capture/failure-history-count.log" 2>/dev/null || true
    fi
    if (( ${#pids[@]} )); then
        kill "${pids[@]}" 2>/dev/null || true
        wait || true
    fi
    for mount in doc gvfs; do
        if [[ -d "$XDG_RUNTIME_DIR/$mount" ]]; then
            fusermount3 -uz "$XDG_RUNTIME_DIR/$mount" 2>/dev/null || true
        fi
    done
    rm -rf -- "$tmp"
}
trap cleanup EXIT
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_RUNTIME_DIR="$tmp/run"
export XDG_STATE_HOME="$HOME/.local/state" XDG_CACHE_HOME="$HOME/.cache" XDG_DATA_HOME="$HOME/.local/share"
export CODEX_HOME="$HOME/.codex" XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=mango
export WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=1
export QT_QPA_PLATFORM=wayland LIBGL_ALWAYS_SOFTWARE=1 THEME_APPLY_QUIET=1 GIO_USE_VFS=local
export DBUS_SYSTEM_BUS_ADDRESS="unix:path=$tmp/no-system"
unset WAYLAND_DISPLAY DISPLAY HYPRLAND_INSTANCE_SIGNATURE MANGO_INSTANCE_SIGNATURE NIRI_SOCKET UMBRIEL_SOCKET QS_CONFIG_PATH
mkdir -m 700 -p "$HOME" "$XDG_RUNTIME_DIR" "$XDG_STATE_HOME/quickshell"
stow --dir="$repo" --target="$HOME" --no-folding quickshell theme-engine matugen wallpapers hypr
cp --remove-destination "$repo/quickshell/.config/quickshell/shell.qml" "$XDG_CONFIG_HOME/quickshell/shell.qml"
ln -s "$repo/fish/.config/starship_base.toml" "$XDG_CONFIG_HOME/starship_base.toml"
DBUS_SESSION_BUS_ADDRESS="unix:path=$tmp/no-session" \
    "$XDG_CONFIG_HOME/theme-engine/theme-apply" catppuccin >"$capture/theme.log" 2>&1
cat >"$tmp/mango.conf" <<'MANGO'
monitor_rule=name:HEADLESS-1,width:1280,height:720,refresh:60,scale:1
MANGO
mango -c "$tmp/mango.conf" >"$capture/mango.log" 2>&1 & pids+=($!)
for ((i=0; i<100; i++)); do
    socket=$(find "$XDG_RUNTIME_DIR" -maxdepth 1 -name 'wayland-*' -type s -print -quit)
    [[ -n "$socket" ]] && break
    sleep .05
done
export WAYLAND_DISPLAY="${socket##*/}"
dbus-update-activation-environment HOME XDG_RUNTIME_DIR XDG_CONFIG_HOME XDG_CURRENT_DESKTOP WAYLAND_DISPLAY GIO_USE_VFS
[[ -n "$WAYLAND_DISPLAY" ]]
"$(command -v quickshell)" --no-color >"$capture/shell.log" 2>&1 & shell=$!; pids+=("$shell")
ipc() { qs ipc call "$@"; }
await_value() {
    local expected=$1 found=""
    shift
    for ((i=0; i<45; i++)); do
        found=$("$@" 2>/dev/null || true)
        [[ "$found" == "$expected" ]] && return 0
        sleep .05
    done
    printf 'Expected %s from %s, got %s\n' "$expected" "$*" "$found" >&2
    return 1
}
await_value 0 ipc notifs historyCount
send() { notify-send --print-id --app-name="Atlas pipeline test" "$@"; }
state="$XDG_STATE_HOME/quickshell/notifications.json"
summary() {
    jq -r --arg id "$1" '.history[] | select(.id|tostring==$id) | .summary' "$state"
}
close() {
    busctl --user call org.freedesktop.Notifications /org/freedesktop/Notifications \
        org.freedesktop.Notifications CloseNotification u "$1" >/dev/null
}

"$XDG_CONFIG_HOME/quickshell/scripts/codex-notify" --configure
hook=$(python3 -c 'import pathlib,tomllib; print(tomllib.loads((pathlib.Path.home()/".codex/config.toml").read_text())["notify"][0])')
start=$(date +%s%N)
"$hook" '{"type":"agent-turn-complete","last-assistant-message":"private fixture"}'
await_value 1 ipc notifs count
printf 'Codex event to visible model: %d ms\n' "$(( ($(date +%s%N) - start) / 1000000 ))"
await_value true jq -r '.history[0] | .appName=="Codex" and .summary=="Codex finished" and .body=="The response is ready."' "$state"
sleep .4
grim "$capture/codex-popup.png"
"$repo/hypr/.config/hypr/scripts/tests/notif-fault-inject" >"$capture/fault-injection.log"
temp_id=$(send -t 850 "Temporary")
await_value "Temporary|" ipc notifs textOf "$temp_id"
await_value -1 ipc notifs indexOf "$temp_id"
await_value true jq -r --argjson id "$temp_id" '.history[] | select(.id==$id) | .unread' "$state"
# A sender may reuse its ID long after the card expired. One change to
# both title and body should produce one fresh card and one inbox row.
before=$(ipc notifs historyCount)
[[ $(send -t 1300 -r "$temp_id" "New message" "After expiry") == "$temp_id" ]]
await_value "New message|After expiry" ipc notifs textOf "$temp_id"
await_value "New message" summary "$temp_id"
[[ $(ipc notifs historyCount) == "$before" ]]
sleep .4
grim "$capture/after-expiry.png"
await_value -1 ipc notifs indexOf "$temp_id"
id=$(send -t 0 "Before replacement")
await_value "Before replacement" summary "$id"
[[ $(send -t 0 --replace-id="$id" "After replacement") == "$id" ]]
await_value "After replacement" summary "$id"
sleep 5
[[ $(ipc notifs textOf "$id") == "After replacement|" ]]
close "$id"
await_value -1 ipc notifs indexOf "$id"

critical=$(send --urgency=critical --expire-time=50 "Critical")
await_value "Critical|" ipc notifs textOf "$critical"
sleep .25
[[ $(ipc notifs textOf "$critical") == "Critical|" ]]
close "$critical"
await_value -1 ipc notifs indexOf "$critical"

for number in {1..8}; do send "Burst $number" >/dev/null; done
expected=$(ipc prefs get notifs.maxVisiblePopups)
[[ $(ipc notifs count) -le "$expected" ]]
sleep .5
grim "$capture/burst.png"
await_value 8 jq '[.history[] | select(.summary|startswith("Burst "))] | length' "$state"
[[ $(ipc notifs toggleCentre) == open ]]
await_value 0 ipc notifs count
await_value 0 jq '[.history[] | select(.unread==true)] | length' "$state"
sleep .5
grim "$capture/inbox.png"
blocked=$(send "Arrived with inbox open")
await_value "Arrived with inbox open" summary "$blocked"
[[ $(ipc notifs count) == 0 ]]
[[ $(send -r "$blocked" "Updated with inbox open") == "$blocked" ]]
await_value "Updated with inbox open" summary "$blocked"
[[ $(ipc notifs toggleCentre) == closed ]]
sleep .35
[[ $(ipc notifs count) == 0 ]]
[[ $(send -r "$blocked" "Updated after reading") == "$blocked" ]]
await_value "Updated after reading|" ipc notifs textOf "$blocked"
await_value true jq -r --argjson id "$blocked" '.history[0] | .id==$id and .unread' "$state"
close "$blocked"
await_value 0 ipc notifs count

before=$(ipc notifs historyCount)
# Exercise the normal filesystem-driven reload with a disposable copy.
loaded=$(rg -c 'Configuration Loaded' "$capture/shell.log")
printf '\n' >>"$XDG_CONFIG_HOME/quickshell/shell.qml"
await_value "$((loaded + 1))" rg -c 'Configuration Loaded' "$capture/shell.log"
await_value "$before" ipc notifs historyCount
await_value 0 ipc notifs count
after=$(send "Arrived after reload")
await_value "Arrived after reload|" ipc notifs textOf "$after"
await_value "$((before + 1))" ipc notifs historyCount
sleep .4
grim "$capture/after-reload.png"
close "$after"

mkdir -p "$XDG_CACHE_HOME"
printf 'on\n' >"$XDG_CACHE_HOME/gaming-mode"
sleep .3
muted=$(send "Arrived during gaming mode")
await_value "$((before + 2))" ipc notifs historyCount
await_value "Arrived during gaming mode" summary "$muted"
await_value 0 ipc notifs count
printf 'off\n' >"$XDG_CACHE_HOME/gaming-mode"
sleep .3
await_value 0 ipc notifs count

for style in atlas pixel-quest windows macos home-computer paper; do
    DBUS_SESSION_BUS_ADDRESS="unix:path=$tmp/no-session" \
        "$XDG_CONFIG_HOME/theme-engine/theme-apply" --desktop "$style"
    id=$(send -t 1100 "Desktop review" "Popup on the $style desktop")
    await_value "Desktop review|Popup on the $style desktop" ipc notifs textOf "$id"
    sleep .36
    grim "$capture/$style.png"
    await_value -1 ipc notifs indexOf "$id"
done

# Reproduce a long Codex turn finishing while the user is away.
[[ $(ipc prefs set notifs.popupTimeoutMs 2000) == true ]]
"$XDG_CONFIG_HOME/hypr/scripts/bar-visibility.sh" idle hide
await_value hidden-idle ipc bar status
"$hook" '{"type":"agent-turn-complete"}'
await_value 1 ipc notifs count
await_value 2 jq '[.history[] | select(.appName=="Codex")] | length' "$state"
completion=$(jq '.history[0].id' "$state")
ordinary=$(send -t 650 "Regular idle notification")
await_value -1 ipc notifs indexOf "$ordinary"
sleep 2.2
await_value 0 ipc notifs indexOf "$completion"
"$XDG_CONFIG_HOME/hypr/scripts/bar-visibility.sh" idle show
await_value visible ipc bar status
sleep .55
await_value 0 ipc notifs indexOf "$completion"
grim "$capture/codex-resumed.png"
await_value -1 ipc notifs indexOf "$completion"
kill "$shell"
wait "$shell" || true
pids=("${pids[0]}")
jq '.dnd = true' "$state" >"$tmp/notifications.json"
mv "$tmp/notifications.json" "$state"
quickshell --no-color >"$capture/restarted.log" 2>&1 & pids+=($!)
await_value 0 ipc notifs count
"$hook" '{"type":"agent-turn-complete"}'
await_value 3 jq '[.history[] | select(.appName=="Codex")] | length' "$state"
[[ $(ipc notifs count) == 0 ]]
await_value true jq -r '.history[0].unread' "$state"
jq -e '[.history[] | select(.appName=="Codex") | .key] | unique | length == 3' "$state" >/dev/null
printf 'Delivery, actions, replacement, expiry, bursts, unread badges, six themes, reload, idle resume and DND passed.\n'
