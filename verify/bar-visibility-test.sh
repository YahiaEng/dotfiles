#!/usr/bin/env bash
set -euo pipefail

repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
mkdir "$fixture/bin" "$fixture/home"

# Check that publication succeeds with Quickshell IPC unavailable.
printf '#!/usr/bin/env bash\ntouch "$HOME/ipc-called"\nexit 1\n' > "$fixture/bin/qs"
chmod +x "$fixture/bin/qs"
owner() {
    env HOME="$fixture/home" PATH="$fixture/bin:$PATH" "$repo/hypr/.config/hypr/scripts/bar-visibility.sh" "$@"
}

state="$fixture/home/.cache/bar-visibility.d/.state"
expect() {
    test "$(cat "$state")" = "$1"
    test "$(owner status)" = "$1"
}

owner reassert
expect visible
owner idle hide
expect hidden-idle
owner fullscreen hide & first=$!
owner idle show & second=$!
wait "$first" "$second"
expect hidden-hard
owner fullscreen show
expect visible
owner idle hide
owner gaming hide
owner idle show
expect hidden-hard
owner gaming show
expect visible
owner keybind toggle
owner idle show
expect hidden-hard
owner keybind toggle
expect visible
test ! -e "$fixture/home/ipc-called"
printf 'Bar visibility publication and wake precedence passed.\n'
