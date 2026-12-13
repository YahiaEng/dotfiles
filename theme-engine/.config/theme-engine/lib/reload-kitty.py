"""Reload only Kitty windows in the calling graphical session."""
import os
import signal
from pathlib import Path

keys = ("XDG_RUNTIME_DIR", "WAYLAND_DISPLAY", "DISPLAY")
session = {key.encode() + b"=" + os.fsencode(os.environ[key])
           for key in keys if key in os.environ}
if not any(entry.startswith((b"WAYLAND_DISPLAY=", b"DISPLAY=")) for entry in session):
    raise SystemExit(0)
for process in Path("/proc").iterdir():
    if not process.name.isdecimal():
        continue
    try:
        if process.stat().st_uid != os.getuid() or (process / "comm").read_text().strip() != "kitty":
            continue
        if session.issubset((process / "environ").read_bytes().split(b"\0")):
            os.kill(int(process.name), signal.SIGUSR1)
    except (OSError, UnicodeError):
        continue
