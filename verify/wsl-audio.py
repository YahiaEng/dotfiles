"""Check scheduling and sample Weaselway playback timing without recording audio."""
import argparse
import json
import os
from pathlib import Path
import subprocess


def check_realtime(service):
    pid = subprocess.check_output(
        ["systemctl", "--user", "show", service, "-p", "MainPID", "--value"],
        text=True, timeout=5,
    ).strip()
    threads = [int(path.parent.name) for path in Path(f"/proc/{pid}/task").glob("*/comm")
               if path.read_text().startswith("data-loop.")]
    if not threads:
        raise SystemExit(f"{service} has no audio data loop")
    for tid in threads:
        # RTKit sets RESET_ON_FORK alongside the scheduling policy.
        policy = os.sched_getscheduler(tid) & ~os.SCHED_RESET_ON_FORK
        if policy not in (os.SCHED_FIFO, os.SCHED_RR):
            raise SystemExit(f"{service} thread {tid} lacks real-time scheduling. Check RTKit.")
        print(f"{service} thread {tid} real-time priority {os.sched_getparam(tid).sched_priority}")


def check_stream(profile, name, expected):
    rows = [row for row in profile if row.get("name") == name]
    if len(rows) != expected or len({row["id"] for row in rows}) != 1:
        raise SystemExit(f"Expected one continuous {name} stream for {expected} cycles, got {len(rows)} samples")
    xruns = rows[-1]["xrun_count"] - rows[0]["xrun_count"]
    unfinished = sum(row["status"] != "finished" for row in rows)
    elapsed = sorted((row["finish"] - row["signal"]) / 1e6 for row in rows
                     if row["status"] == "finished")
    if not elapsed:
        raise SystemExit(f"No completed cycles on {name}")
    p99 = elapsed[int(0.99 * (len(elapsed) - 1))]
    print(f"{name} {len(rows)} cycles, p99 {p99:.3f} ms, {xruns} new xruns, {unfinished} unfinished")
    return not (xruns or unfinished)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cycles", type=int, default=1000, help="number of graph cycles to sample")
    parser.add_argument("--stream", help="also check this playing application's exact pw-top node name")
    args = parser.parse_args()
    if args.cycles < 2:
        parser.error("--cycles must be at least 2")
    for service in ("pipewire.service", "pipewire-pulse.service"):
        check_realtime(service)
    try:
        # At 2,048 frames and 48 kHz a thousand cycles take nearly 43 seconds.
        profile = json.loads(subprocess.check_output(
            ["pw-profiler", "-J", "-n", str(args.cycles)], timeout=10 + args.cycles * .05,
        ))
    except subprocess.TimeoutExpired:
        raise SystemExit("No active audio clock. Connect the viewer and start playback.")
    streams = ["weaselway_rdp_sink", "weaselway-rdp-audio-out"]
    if args.stream:
        streams.append(args.stream)
    results = [check_stream(profile, name, args.cycles) for name in streams]
    if not all(results):
        raise SystemExit("Playback timing errors detected")
