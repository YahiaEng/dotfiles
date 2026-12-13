#!/usr/bin/env bash
# Measure the audible response and restore path in an independent PipeWire graph.
set -euo pipefail
if [[ ${1:-} != --private-bus ]]; then
    exec dbus-run-session -- bash "$0" --private-bus
fi
helper=$(realpath "$(dirname "$0")/../atlas-eq")
stage=$(mktemp -d)
export HOME="$stage/home" XDG_RUNTIME_DIR="$stage/run" XDG_CONFIG_HOME="$stage/config" XDG_STATE_HOME="$stage/state"
export XDG_CACHE_HOME="$stage/cache" XDG_DATA_HOME="$stage/share" DBUS_SYSTEM_BUS_ADDRESS="unix:path=$stage/no-system-bus"
export PIPEWIRE_RUNTIME_DIR="$XDG_RUNTIME_DIR" PULSE_RUNTIME_PATH="$XDG_RUNTIME_DIR/pulse"
export PULSE_SERVER="unix:$PULSE_RUNTIME_PATH/native" GIO_USE_VFS=local
unset PIPEWIRE_REMOTE
mkdir -m 700 -p "$HOME" "$XDG_RUNTIME_DIR" "$stage/bin"
mkdir -p "$XDG_CONFIG_HOME/wireplumber/wireplumber.conf.d"
cat > "$XDG_CONFIG_HOME/wireplumber/wireplumber.conf.d/test.conf" <<'CONF'
wireplumber.profiles = { main = {
    monitor.alsa = disabled
    monitor.bluez = disabled
    monitor.v4l2 = disabled
    monitor.libcamera = disabled
} }
CONF
pids=()
cleanup() {
    for pid in "${pids[@]}"; do kill "$pid" 2>/dev/null || true; done
    wait || true
    rm -r -- "$stage"
}
trap cleanup EXIT
pipewire >"$stage/pipewire.log" 2>&1 & pids+=($!)
wireplumber >"$stage/wireplumber.log" 2>&1 & pids+=($!)
pipewire-pulse >"$stage/pulse.log" 2>&1 & pids+=($!)
# A ready Pulse socket can precede the PipeWire registry and module loader.
for attempt in {1..50}; do
    if pactl load-module module-null-sink sink_name=atlas_test channels=2 rate=48000 >/dev/null 2>&1; then
        break
    fi
    sleep .1
done
pactl set-default-sink atlas_test
"$helper" serve >"$stage/filter.log" 2>&1 & filter_pid=$!
pids+=("$filter_pid")
# The test owns its filter process. A bypass may only stop that process.
export ATLAS_TEST_FILTER="$filter_pid"
cat > "$stage/bin/systemctl" <<'SH'
#!/bin/sh
[ "$*" = "--user stop atlas-equalizer.service" ] && kill "$ATLAS_TEST_FILTER"
SH
chmod +x "$stage/bin/systemctl"
export PATH="$stage/bin:$PATH"
for attempt in {1..50}; do
    if pactl list short sinks | rg -q 'atlas\.eq\.input'; then break; fi
    sleep .1
done
python - "$stage/tone" <<'PY'
import math
import struct
import sys
from pathlib import Path

period = b"".join(struct.pack("<hh", *([int(8000 * math.sin(i * math.tau / 48))] * 2)) for i in range(48))
Path(sys.argv[1]).write_bytes(period * 32_000)
PY
pacat --latency-msec=50 --playback --raw --rate=48000 --channels=2 --format=s16le \
    --client-name=AtlasTest --device=atlas_test < "$stage/tone" & pids+=($!)
sleep .35
stream=$("$helper" status | jq -er '.streams[] | select(.name == "AtlasTest").id')
capture() {
    timeout 2 parec --raw --latency-msec=50 --rate=48000 --channels=2 --format=s16le \
        --device=atlas_test.monitor > "$stage/$1" || [[ $? == 124 ]]
}
"$helper" status | jq -e --arg id "$stream" 'any(.streams[]; .id == $id and (.destination | length > 0) and .equalized == false)' >/dev/null
capture original
"$helper" route "$stream" atlas_test
"$helper" status | jq -e --arg id "$stream" 'any(.streams[]; .id == $id and (.destination | length > 0) and .equalized)' >/dev/null
"$helper" band 5 -12
capture cut
"$helper" flat
capture flat
python - "$stage" <<'PY'
from array import array
from math import log10, sqrt
from pathlib import Path
import sys

def rms(name):
    samples = array("h", (Path(sys.argv[1]) / name).read_bytes())
    tail = samples[(len(samples) // 4) * 2:]
    return [sqrt(sum(x*x for x in channel) / len(channel)) for channel in (tail[::2], tail[1::2])]

for before, cut, flat in zip(rms("original"), rms("cut"), rms("flat"), strict=True):
    response = 20 * log10(cut / before)
    print(f"1 kHz response {response:.2f} dB, Flat {20 * log10(flat / before):.2f} dB")
    assert -12.8 < response < -11.2 and abs(flat / before - 1) < .03
PY
"$helper" preset warm
"$helper" status | jq -e '.gains == [2,3,3,2,0,-1,-1,0,0,0]' >/dev/null
pactl load-module module-null-sink sink_name=atlas_other channels=2 rate=48000 >/dev/null
"$helper" route "$stream" atlas_other
"$helper" status | jq -e '.output == "atlas_other"' >/dev/null
"$helper" bypass
"$helper" status | jq -e --arg id "$stream" '.route == "" and any(.streams[]; .id == $id and .sink == "atlas_test")' >/dev/null
[[ $(pactl get-default-sink) == atlas_test ]]
echo 'Bypass restored the stream and its original output.'

# Unplug the selected playback device during a boost. Only our test graph
# is visible to the filter, and WirePlumber has another sink to fall back to.
test_module=$(pactl load-module module-null-sink sink_name=atlas_unplug channels=2)
"$helper" serve >"$stage/hotplug.log" 2>&1 & filter_pid=$!
pids+=("$filter_pid")
for attempt in {1..50}; do
    pactl list short sinks | rg -q 'atlas\.eq\.input' && break
    sleep .1
done
"$helper" route "$stream" atlas_unplug
sleep .4
pactl unload-module "$test_module"
for attempt in {1..50}; do
    kill -0 "$filter_pid" 2>/dev/null || break
    sleep .1
done
if pactl list short sinks | rg -q 'atlas\.eq\.input'; then
    echo 'The filter stayed connected after device removal.' >&2
    exit 1
fi
[[ $(pactl get-default-sink) == atlas_test ]]
"$helper" status | jq -e --arg id "$stream" 'any(.streams[]; .id == $id and .sink == "atlas_test")' >/dev/null
echo 'Device removal dismantled the filter and restored direct playback.'
