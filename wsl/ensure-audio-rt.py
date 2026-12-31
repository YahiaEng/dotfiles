"""Retry the PipeWire data-loop requests that can miss RTKit at WSL login."""
import os
from pathlib import Path
import subprocess
import sys
import time


RTKIT = "org.freedesktop.RealtimeKit1"
OBJECT = "/org/freedesktop/RealtimeKit1"


def ensure_realtime(service):
    pid = int(subprocess.check_output(
        ["systemctl", "--user", "show", service, "-p", "MainPID", "--value"],
        timeout=2,
    ))
    found = False
    for comm in Path(f"/proc/{pid}/task").glob("*/comm"):
        if not comm.read_text().startswith("data-loop."):
            continue
        found = True
        tid = int(comm.parent.name)
        if os.sched_getscheduler(tid) & ~os.SCHED_RESET_ON_FORK in (os.SCHED_RR, os.SCHED_FIFO):
            continue
        # Keep the daemon's own time limit and RTKit's authorization and priority cap.
        maximum = subprocess.check_output(
            ["busctl", "--system", "get-property", RTKIT, OBJECT, RTKIT, "MaxRealtimePriority"],
            timeout=2,
        )
        priority = min(20, int(maximum.split()[1]))
        subprocess.run(
            ["busctl", "--system", "call", RTKIT, OBJECT, RTKIT,
             "MakeThreadRealtimeWithPID", "ttu", str(pid), str(tid), str(priority)],
            check=True, timeout=2,
        )
        print(f"{service} data loop {tid} granted RTKit priority {priority}")
    if not found:
        raise RuntimeError(f"{service} has no data loop yet")


if __name__ == "__main__":
    pending = {"pipewire.service", "pipewire-pulse.service"}
    for attempt in range(5):
        if attempt:
            time.sleep(0.5)
        for service in pending.copy():
            try:
                ensure_realtime(service)
                pending.remove(service)
            except (OSError, RuntimeError, ValueError, subprocess.SubprocessError) as error:
                if attempt == 4:
                    print(f"{service}: {error}", file=sys.stderr)
        if not pending:
            break
    sys.exit(bool(pending))
