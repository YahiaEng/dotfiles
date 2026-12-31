#!/usr/bin/env bash
# Check the compositor's layer geometry after a monitor change. Ask
# Quickshell to recreate the affected output's bars in place. Restart the
# shell only if that repair fails and it no longer holds the secure lock.
#
# --check retains the exact quickshell-bar presence probe for diagnostics.

set -euo pipefail

MODE="watch"
case "${1:-}" in
    "") MODE="watch" ;;
    --check) MODE="check" ;;
    --dry-run) MODE="dry-run" ;;
    *)
        echo "usage: $0 [--check|--dry-run]" >&2
        exit 2
        ;;
esac

# Headless/no-session safety (mirrors quickshell-launch.sh's guard paths
# and the retired listener's own): if XDG_RUNTIME_DIR or
# HYPRLAND_INSTANCE_SIGNATURE is unset, exit 0 immediately — never block,
# never spin. --check needs no socket at all and must still work without
# one (it only shells out to hyprctl), so this guard only applies to
# watch/dry-run modes below, after the socket path is known not to exist.
#
# Exit 0 here, not exit 1: under the unit added alongside this script,
# Restart=on-failure means a clean exit degrades to a logged skip and can
# NEVER enter a restart cycle — the same reasoning quickshell.service's
# header gives for quickshell-launch.sh's two guard paths (missing
# binary, missing shell.qml). A headless/no-session environment is not a
# failure of this watchdog; it is simply nothing to watch yet.
if [[ "$MODE" != "check" ]]; then
    if [[ -z "${XDG_RUNTIME_DIR:-}" || -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
        exit 0
    fi
fi

SOCKET_PATH=""
if [[ -n "${XDG_RUNTIME_DIR:-}" && -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    SOCKET_PATH="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock"
fi

if [[ "$MODE" != "check" ]]; then
    if [[ ! -S "$SOCKET_PATH" ]]; then
        exit 0
    fi
fi

exec python3 - "$SOCKET_PATH" "$MODE" <<'PYEOF'
import ctypes
import json
import os
import select
import socket
import struct
import subprocess
import sys
import time
from pathlib import Path

SOCKET_PATH = sys.argv[1]
MODE = sys.argv[2]  # "watch" | "check" | "dry-run"
LOCK_STATE = Path(SOCKET_PATH).with_name("quickshell-lock.state")
FILE_EVENT = struct.Struct("iIII")
IN_CLOSE_WRITE = 0x08
IN_MOVED_TO = 0x80

# Tunables, each read from an env override with the shipped value as the
# default, so the test harness can compress a 15-minute rate-limit window
# into seconds without editing this file. Parsed defensively — a
# malformed override falls back to the default rather than crashing the
# watchdog at session start.
def _env_float(name, default):
    try:
        return float(os.environ.get(name, default))
    except (TypeError, ValueError):
        return float(default)

def _env_int(name, default):
    try:
        return int(float(os.environ.get(name, default)))
    except (TypeError, ValueError):
        return int(default)

DEBOUNCE = _env_float("BAR_WATCHDOG_DEBOUNCE_SEC", 0.25)
MIN_INTERVAL = _env_float("BAR_WATCHDOG_MIN_INTERVAL_SEC", 30)
MAX_RESTARTS = _env_int("BAR_WATCHDOG_MAX_RESTARTS", 3)
WINDOW_SEC = _env_float("BAR_WATCHDOG_WINDOW_SEC", 900)

BAR_NAMESPACE = "quickshell-bar"
MAP_SETTLE = 0.2
REMAP_SETTLE = 0.45
UNLOCK_CHECK = 0.25

# Deliberately closed set — this tuple is the single place to widen it.
# Any other event name (activewindow, workspace, fullscreen, ...) is
# ignored before its payload is even examined.
MONITOR_EVENTS = ("monitoradded", "monitoraddedv2", "monitorremoved")

_restart_timestamps = []


def log(msg):
    # stdout only — under the unit this lands in the journal, so there is
    # no log file and no rotation logic to maintain. flush=True is
    # required, not decorative: stdout is a pipe under systemd and would
    # otherwise block-buffer.
    print(f"bar-watchdog: {msg}", flush=True)


def compositor_layers():
    try:
        result = subprocess.run(
            ["hyprctl", "layers", "-j"],
            capture_output=True,
            text=True,
            check=False,
            timeout=5,
        )
    except (OSError, subprocess.TimeoutExpired):
        return None

    if result.returncode != 0:
        return None

    try:
        data = json.loads(result.stdout)
    except (json.JSONDecodeError, TypeError):
        return None

    return data if isinstance(data, dict) else None


def output_layers(entry):
    levels = entry.get("levels") if isinstance(entry, dict) else None
    if not isinstance(levels, dict):
        return []
    return [
        surface for group in levels.values() if isinstance(group, list)
        for surface in group if isinstance(surface, dict)
    ]


def bar_surface_present(data):
    return any(
        layer.get("namespace") == BAR_NAMESPACE
        for entry in data.values() for layer in output_layers(entry)
    )


def shell_ipc(target, *args):
    try:
        return subprocess.check_output(
            ["qs", "ipc", "call", "--", target, *args],
            stderr=subprocess.DEVNULL, text=True, timeout=1,
        ).strip()
    except (OSError, subprocess.SubprocessError):
        return None


def at_edge(layer, screen, edge):
    x, y, width, height = (layer.get(key) for key in ("x", "y", "w", "h"))
    if not all(isinstance(value, (float, int)) for value in (x, y, width, height)):
        return False
    if width <= 0 or height <= 0:
        return False
    if edge == "top":
        offset = y - screen["y"]
    elif edge == "bottom":
        offset = screen["y"] + screen["height"] - (y + height)
    elif edge == "left":
        offset = x - screen["x"]
    else:
        offset = screen["x"] + screen["width"] - (x + width)
    # Allow themed margins and a neighbouring rail, while rejecting a centered layer.
    return -1 <= offset <= 48


def misplaced_bars(data):
    try:
        plan = json.loads(shell_ipc("bar", "surfacePlan") or "null")
        if not plan:
            return None
        candidates = [screen for screen in plan if screen["output"] in data]
        if not candidates:
            return None
        missing = []
        for screen in candidates:
            output = screen["output"]
            layers = output_layers(data[output])
            for namespace, edge in screen["panels"]:
                matches = [layer for layer in layers if layer.get("namespace") == namespace]
                if len(matches) != 1 or not at_edge(matches[0], screen, edge):
                    missing.append(output)
                    break
        return missing
    except (ValueError, TypeError, KeyError):
        return None


def recover(dry_run):
    now = time.monotonic()
    # Prune the restart-timestamp list to the rolling window.
    global _restart_timestamps
    _restart_timestamps = [t for t in _restart_timestamps if now - t < WINDOW_SEC]

    if _restart_timestamps and (now - _restart_timestamps[-1]) < MIN_INTERVAL:
        log(f"cooldown active (min interval {MIN_INTERVAL}s) — skip restart")
        return

    if len(_restart_timestamps) >= MAX_RESTARTS:
        log(
            f"rate limit reached ({MAX_RESTARTS} restarts in {WINDOW_SEC}s "
            "window) — skip restart, a genuinely broken shell must not be "
            "respawned in a loop"
        )
        return

    # Record the timestamp in dry-run too, so the rate limiter is the
    # same code path under test as in production.
    _restart_timestamps.append(now)

    if dry_run:
        log("WOULD RESTART quickshell.service")
        return

    try:
        result = subprocess.run(
            ["systemctl", "--user", "restart", "quickshell.service"],
            check=False,
            timeout=30,
        )
        log(f"restarted quickshell.service (rc={result.returncode})")
    except (OSError, subprocess.TimeoutExpired) as exc:
        log(f"restart attempt failed: {exc}")


def session_locked():
    try:
        return LOCK_STATE.read_text().strip() == "locked"
    except FileNotFoundError:
        return False
    except OSError as exc:
        log(f"cannot read lock state — deferring bar restart: {exc}")
        return True


def watch_lock_state():
    # QML atomically replaces the marker after the compositor unlocks.
    # Watching its directory also catches unlocks with no monitor events.
    libc = ctypes.CDLL(None)
    fd = libc.inotify_init1(os.O_CLOEXEC | os.O_NONBLOCK)
    if fd < 0:
        return None
    if libc.inotify_add_watch(fd, os.fsencode(LOCK_STATE.parent), IN_MOVED_TO | IN_CLOSE_WRITE) < 0:
        os.close(fd)
        return None
    return fd


def unlock_event(fd):
    events = os.read(fd, 8192)
    cursor = 0
    changed = False
    while cursor < len(events):
        _, _, _, length = FILE_EVENT.unpack_from(events, cursor)
        cursor += FILE_EVENT.size
        changed |= events[cursor:cursor + length].rstrip(b"\0") == os.fsencode(LOCK_STATE.name)
        cursor += length
    if changed:
        try:
            return LOCK_STATE.read_text().strip() == "unlocked"
        except OSError:
            pass
    return False


def evaluate(dry_run, phase):
    data = compositor_layers()
    if not data or not any(name and name != "FALLBACK" for name in data):
        log("indeterminate — hyprctl layers -j unreadable/non-JSON, no action")
        return
    misplaced = misplaced_bars(data)
    if misplaced == [] or (misplaced is None and bar_surface_present(data)):
        log("bar surface present — no action")
        return

    if misplaced and not dry_run and phase == "monitor":
        # The plan can advance before the compositor has mapped its layers.
        return "verify"
    if misplaced and not dry_run and phase != "remount":
        repaired = [output for output in misplaced if shell_ipc("bar", "remount", output) == "true"]
        if repaired:
            log("remounted bar layers on " + ", ".join(repaired))
            return "remount"

    # The shell owns the secure lock. A restart must wait for unlock.
    if session_locked() or shell_ipc("lock", "isLocked") == "true":
        log("session locked — deferring bar restart")
        return "unlock"

    recover(dry_run)


if MODE == "check":
    data = compositor_layers()
    present = bar_surface_present(data) if data is not None else None
    if present is True:
        print("present")
        sys.exit(0)
    if present is False:
        print("absent")
        sys.exit(1)
    print("indeterminate")
    sys.exit(2)

# watch / dry-run modes below.
DRY_RUN = MODE == "dry-run"

s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
try:
    s.connect(SOCKET_PATH)
except OSError:
    sys.exit(0)

# Announce liveness once at connect time so the journal always carries
# evidence the watchdog is actually attached and watching, independent
# of whether a monitor event has fired yet — the unit can otherwise run
# for hours in complete silence (correct, but unverifiable at a glance).
log(f"watching {SOCKET_PATH} for monitor events and unlocks (mode={MODE})")

lock_watch = watch_lock_state()
watched = [s] if lock_watch is None else [s, lock_watch]
buf = b""
pending_deadline = None  # time.monotonic() deadline, or None if idle
pending_check = "monitor"

while True:
    if pending_deadline is None:
        timeout = None  # block at zero CPU until an event arrives
    else:
        timeout = max(0.0, pending_deadline - time.monotonic())

    # select, not a bare recv: one thread has to serve both a blocking
    # read and an expiring debounce timer. timeout=None blocks at zero
    # CPU when nothing is pending; a finite timeout lets the debounce
    # deadline actually expire and be evaluated even if no further event
    # arrives.
    try:
        readable, _, _ = select.select(watched, [], [], timeout)
    except OSError:
        break

    if not readable:
        # While locked, wait on the state file without repeatedly probing layers.
        if pending_check == "unlock" and session_locked():
            pending_deadline = time.monotonic() + UNLOCK_CHECK
            continue
        pending_deadline = None
        result = evaluate(DRY_RUN, pending_check)
        pending_check = result or "monitor"
        if result == "verify":
            pending_deadline = time.monotonic() + MAP_SETTLE
        elif result == "remount":
            pending_deadline = time.monotonic() + REMAP_SETTLE
        elif result == "unlock" and lock_watch is None:
            pending_deadline = time.monotonic() + UNLOCK_CHECK
        continue

    if lock_watch in readable and unlock_event(lock_watch):
        pending_deadline = time.monotonic() + DEBOUNCE
        pending_check = "monitor"
    if s not in readable:
        continue

    try:
        chunk = s.recv(4096)
    except OSError:
        break

    if not chunk:
        # EOF: the compositor closed the connection (session exit). An
        # unconditional loop around a dead read would peg a core at 100%
        # for the rest of uptime — reproduced verbatim in spirit from the
        # retired listener's own guard. Break, exit 0, never spin.
        break

    buf += chunk
    while b"\n" in buf:
        line, buf = buf.split(b"\n", 1)
        text = line.decode("utf-8", errors="replace")
        event, _, payload = text.partition(">>")
        del payload  # never parsed for non-monitor events, deliberately

        if DRY_RUN:
            log(f"event seen: {event}")

        if event not in MONITOR_EVENTS:
            # Ignore every other event name. Window titles and classes
            # are never parsed here — the payload is not even inspected
            # once the event name fails this check.
            continue

        # A further event before the debounce expires PUSHES the
        # deadline out — a sleep/wake burst collapses into one judgement,
        # and the surface gets time to settle before it is judged
        # missing.
        pending_deadline = time.monotonic() + DEBOUNCE
        pending_check = "monitor"

sys.exit(0)
PYEOF
