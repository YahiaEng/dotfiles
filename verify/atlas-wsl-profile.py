"""Measure the live Atlas WSL session. Leave the keyboard and pointer idle during the run."""
import argparse
import json
import os
from pathlib import Path
import socket
import statistics
import subprocess
import time

from evdev import UInput, ecodes as keys


def command(*args):
    return subprocess.check_output(args, text=True, timeout=5).strip()


def service_pid(name):
    pid = command("systemctl", "--user", "show", name, "-p", "MainPID", "--value")
    if not pid.isdecimal() or int(pid) <= 0:
        raise SystemExit(f"{name} is not running")
    return pid


def cpu_seconds(pid):
    fields = Path(f"/proc/{pid}/stat").read_text().rsplit(") ", 1)[1].split()
    return (int(fields[11]) + int(fields[12])) / os.sysconf("SC_CLK_TCK")


def measure(pids, action):
    before = [cpu_seconds(pid) for pid in pids]
    start = time.monotonic()
    samples = action()
    elapsed = time.monotonic() - start
    cpu = [round(100 * (cpu_seconds(p) - a) / elapsed, 2) for p, a in zip(pids, before)]
    memory = Path(f"/proc/{pids[0]}/smaps_rollup").read_text().splitlines()
    pss = next(int(line.split()[1]) for line in memory if line.startswith("Pss:"))
    print(f"CPU % (Atlas, Hyprland, Weaselway) {cpu}, Atlas end PSS {pss / 1024:.1f} MiB")
    if samples:
        print(f"Warm map ms {samples}, median {statistics.median(samples):.1f}")


def wait_layer(events, event):
    deadline = time.monotonic() + 4
    buffer = b""
    while time.monotonic() < deadline:
        chunk = events.recv(65536)
        if not chunk:
            raise RuntimeError("Hyprland event stream closed")
        *lines, buffer = (buffer + chunk).split(b"\n")
        if event.encode() in lines:
            return
    raise TimeoutError(event)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--live", action="store_true", required=True,
                        help="send Super+Tab and Super+W to the current desktop")
    parser.add_argument("--runs", type=int, default=6)
    args = parser.parse_args()
    instances = json.loads(command("hyprctl", "instances", "-j"))
    if len(instances) != 1 or args.runs < 1:
        parser.error("use one Hyprland session and a positive run count")
    instance = instances[0]
    shell = service_pid("quickshell")
    pids = [shell, instance["pid"], service_pid("weaselwayd")]
    address = Path(os.environ["XDG_RUNTIME_DIR"]) / "hypr" / instance["instance"] / ".socket2.sock"

    def ipc(target, method):
        return command("qs", "ipc", "--pid", shell, "call", target, method)

    def require_idle():
        if (ipc("lock", "isLocked") != "false" or ipc("launcher", "status")
                or "active=false" not in ipc("overview", "status")):
            raise SystemExit("Unlock the session and close the launcher and overview first")

    require_idle()
    print("Idle (8 seconds)", flush=True)
    measure(pids, lambda: time.sleep(8))
    capabilities = {keys.EV_KEY: list(range(1, 127))}
    with UInput(capabilities, name="Atlas performance keyboard") as keyboard:
        time.sleep(0.75)
        for key, target in [(keys.KEY_TAB, "overview"), (keys.KEY_W, "launcher")]:
            print(target, flush=True)

            def cycle():
                require_idle()
                with socket.socket(socket.AF_UNIX) as events:
                    events.settimeout(4)
                    events.connect(str(address))
                    keyboard.write(keys.EV_KEY, keys.KEY_LEFTMETA, 1)
                    keyboard.syn()
                    try:
                        time.sleep(0.04)
                        start = time.monotonic()
                        keyboard.write(keys.EV_KEY, key, 1)
                        keyboard.syn()
                    finally:
                        keyboard.write(keys.EV_KEY, key, 0)
                        keyboard.syn()
                        keyboard.write(keys.EV_KEY, keys.KEY_LEFTMETA, 0)
                        keyboard.syn()
                    wait_layer(events, "openlayer>>quickshell-" + target)
                    latency = (time.monotonic() - start) * 1000
                    time.sleep(0.72)
                    status = ipc(target, "status")
                    if not (status == "wallpaper" if target == "launcher" else "active=true" in status):
                        raise RuntimeError(f"Unexpected {target} status")
                    ipc(target, "toggle")
                    wait_layer(events, "closelayer>>quickshell-" + target)
                    time.sleep(0.4)
                    return round(latency, 1)

            print(f"First map {cycle()} ms")
            measure(pids, lambda: [cycle() for _ in range(args.runs)])
    require_idle()


if __name__ == "__main__":
    main()
