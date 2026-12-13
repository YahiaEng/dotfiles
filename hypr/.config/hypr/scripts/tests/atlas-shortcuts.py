#!/usr/bin/env python3
"""Run the production shortcut family in disposable compositor sessions."""

import argparse
from contextlib import ExitStack
import io
import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import sys
import tempfile
import time

from PIL import Image, ImageChops
from atlas_test_keyboard import Keyboard

REPO = Path(__file__).resolve().parents[5]
SESSIONS = ("mango", "umbriel", "niri", "hyprland")


def wait_for(probe, description, seconds=10):
    until = time.monotonic() + seconds
    while time.monotonic() < until:
        try:
            result = probe()
            if result:
                return result
        except (FileNotFoundError, IndexError, subprocess.CalledProcessError, ValueError):
            pass
        time.sleep(0.12)
    raise AssertionError("Timed out waiting for " + description)


def stage(name, directory, captures, cleanup):
    home = directory / "home"
    runtime = directory / "run"
    config = home / ".config"
    config.mkdir(parents=True)
    runtime.mkdir(mode=0o700)
    env = {k: os.environ[k] for k in ("PATH", "LANG", "DBUS_SESSION_BUS_ADDRESS") if k in os.environ}
    env.update(
        HOME=str(home),
        XDG_RUNTIME_DIR=str(runtime),
        XDG_CONFIG_HOME=str(config),
        XDG_CURRENT_DESKTOP=name,
        XDG_SESSION_DESKTOP=name,
        QT_QPA_PLATFORM="wayland",
        XDG_SESSION_TYPE="wayland",
        NO_AT_BRIDGE="1",
        LIBGL_ALWAYS_SOFTWARE="1",
        PULSE_SERVER=f"unix:{runtime}/pulse/native",
        PIPEWIRE_RUNTIME_DIR=str(runtime),
        DBUS_SYSTEM_BUS_ADDRESS=f"unix:path={directory}/no-system-bus",
    )
    (config / "quickshell").symlink_to(REPO / "quickshell/.config/quickshell")
    (config / "theme-engine").symlink_to(REPO / "theme-engine/.config/theme-engine")
    shutil.copytree(REPO / "hypr/.config/hypr", config / "hypr", symlinks=True)
    theme = Path(os.environ["ATLAS_TEST_THEME"])
    if theme.exists():
        shutil.copytree(theme, home / ".local/state/theme")

    def launch(argv, log, override=None):
        stream = cleanup.enter_context((captures / (log + ".log")).open("w"))
        proc = subprocess.Popen(
            argv,
            env=env | (override or {}),
            stdout=stream,
            stderr=subprocess.STDOUT,
            start_new_session=True,
        )

        def stop():
            try:
                os.killpg(proc.pid, signal.SIGTERM)
                proc.wait(timeout=3)
            except subprocess.TimeoutExpired:
                os.killpg(proc.pid, signal.SIGKILL)
                proc.wait()
            except ProcessLookupError:
                pass

        cleanup.callback(stop)
        return proc

    def cmd(*args):
        return subprocess.check_output(
            args, env=env, stderr=subprocess.DEVNULL, text=True, timeout=5
        ).strip()

    def query(*args):
        return json.loads(cmd(*args))

    def sockets():
        return {p for p in runtime.glob("wayland-*") if p.is_socket()}

    parent = None
    if name in ("niri", "hyprland"):
        host = directory / "host.conf"
        host.write_text("border_px=0\ngap_outer_horizontal=0\ngap_outer_vertical=0\n")
        launch(["mango", "-c", host], "host", {"WLR_BACKENDS": "headless", "WLR_RENDERER": "pixman"})
        parent = wait_for(lambda: next(iter(sockets()), None), "headless parent")
        env["WAYLAND_DISPLAY"] = parent.name
    original = sockets()
    if name == "hyprland":
        conf = config / "hypr/hyprland.lua"
        conf.write_text(conf.read_text().replace('require("config.autostart")', ""))
        launch(["Hyprland", "-c", conf], name)
    else:
        shutil.copytree(REPO / name / ".config" / name, config / name)
        filename, startup = {
            "niri": ("config.kdl", "spawn-at-startup "),
            "umbriel": ("config.toml", "autostart = "),
            "mango": ("config.conf", "exec_once="),
        }[name]
        conf = config / name / filename
        content = "\n".join(line for line in conf.read_text().splitlines() if not line.startswith(startup))
        if name == "niri":
            # Windowed Niri defaults its Mod alias to Alt. Match the physical seat.
            content = content.replace("input {", 'input {\n    mod-key-nested "Super"', 1)
        else:
            env.update(WLR_BACKENDS="headless", WLR_RENDERER="pixman", WLR_HEADLESS_OUTPUTS="2")
        if name == "umbriel":
            content += '\n[output."HEADLESS-2"]\nscale = 1.25\n'
        conf.write_text(content + "\n")
        launch([name, "-c", conf], name)
    child = wait_for(lambda: next(iter(sockets() - original), None), name + " Wayland socket")
    env["WAYLAND_DISPLAY"] = child.name
    if name == "mango":
        env["MANGO_INSTANCE_SIGNATURE"] = str(next(runtime.glob("mango-*.sock")))
    elif name == "umbriel":
        env["UMBRIEL_SOCKET"] = str(
            wait_for(lambda: next(runtime.rglob("*umbriel*.sock"), None), "Umbriel IPC")
        )
    elif name == "niri":
        env["NIRI_SOCKET"] = str(next(runtime.glob("niri*.sock")))
    else:
        env["HYPRLAND_INSTANCE_SIGNATURE"] = next((runtime / "hypr").iterdir()).name
    keyboard = Keyboard(parent or child)
    cleanup.callback(keyboard.sock.close)
    launch(["qs"], "shell")
    wait_for(lambda: "target launcher" in cmd("qs", "ipc", "show"), "Atlas IPC")
    time.sleep(0.7)

    def output():
        if name == "mango":
            return next(m["name"] for m in query("mmsg", "get", "all-monitors")["monitors"] if m["active"])
        if name == "umbriel":
            return next(m["name"] for m in query("umbriel", "outputs", "--json") if m["focused"])
        if name == "niri":
            return query("niri", "msg", "-j", "focused-output")["name"]
        return next(m["name"] for m in query("hyprctl", "-j", "monitors") if m["focused"])

    def surfaces():
        if name == "mango":
            return [(l["name"], l["monitor"]) for l in query("mmsg", "get", "all-layers")["layers"]] + [
                (w["title"], w["monitor"])
                for w in query("mmsg", "get", "all-clients")["clients"]
                if w["is_visible"]
            ]
        if name == "umbriel":
            return [(l["namespace"], l["output"]) for l in query("umbriel", "layers", "--json")] + [
                (w["title"], w["output"]) for w in query("umbriel", "windows", "--json") if w["visible"]
            ]
        if name == "niri":
            spaces = {w["id"]: w["output"] for w in query("niri", "msg", "-j", "workspaces")}
            return [(l["namespace"], l["output"]) for l in query("niri", "msg", "-j", "layers")] + [
                (w["title"], spaces.get(w["workspace_id"])) for w in query("niri", "msg", "-j", "windows")
            ]
        monitors = {m["id"]: m["name"] for m in query("hyprctl", "-j", "monitors")}
        return [
            (l["namespace"], out)
            for out, v in query("hyprctl", "-j", "layers").items()
            for group in v["levels"].values()
            for l in group
        ] + [
            (w["title"], monitors.get(w["monitor"]))
            for w in query("hyprctl", "-j", "clients")
            if w["mapped"]
        ]

    def shot(out):
        # Native Niri doesn't expose wlr-screencopy. Its single nested output
        # is mapped to the headless parent's only window.
        args = ["grim", "-"] if name == "niri" else ["grim", "-o", out, "-"]
        data = subprocess.check_output(
            args, env=env | ({"WAYLAND_DISPLAY": parent.name} if name == "niri" else {}), timeout=6
        )
        return Image.open(io.BytesIO(data)).convert("RGB")

    out = output()
    bottom_bar = cmd("qs", "ipc", "call", "prefs", "get", "bar.layout") in ("dock", "taskbar")
    cases = [
        ("clipboard", "Super+C", "quickshell-launcher"),
        ("capture", "Print", "quickshell-launcher"),
        ("apps", "Super+Space", "quickshell-launcher"),
        ("settings", "Super+Comma", "Settings"),
        ("dashboard", "Super+D", "quickshell-dashboard"),
        ("inbox", "Super+N", "quickshell-notif-centre"),
        ("overview", "Super+Tab", "quickshell-desktop-switcher" if bottom_bar else "quickshell-overview"),
    ]

    def visible(surface):
        return any(title.startswith(surface) and monitor == out for title, monitor in surfaces())

    for label, chord, surface in cases:
        before = shot(out)
        keyboard.chord(chord)
        wait_for(lambda: visible(surface), f"{chord} opening {surface} on {out}")
        if surface == "quickshell-launcher":
            mode = wait_for(lambda: cmd("qs", "ipc", "call", "launcher", "status"), "loaded launcher")
            assert mode == label, (label, mode)
        time.sleep(0.6)
        opened = shot(out)
        opened.save(captures / (label + ".png"))
        changed = ImageChops.difference(before, opened).convert("L").point(lambda v: 255 if v > 10 else 0)
        assert changed.histogram()[255] > 2500, f"{label}: no visible change"
        if label == "overview" and name == "umbriel":
            labels = cmd("qs", "ipc", "call", "overview", "destinations")
            assert labels.split(",") == [f"Workspace {i}" for i in range(1, 6)] + ["AI workspace"], labels
        keyboard.chord("Escape")
        wait_for(lambda: not visible(surface), label + " dismissal")
        print(f"{name} {chord}: {label} on {out}, dismissed", flush=True)

    # Restore the older of two actual session captures byte for byte.
    originals = [(captures / (label + ".png")).read_bytes() for label in ("settings", "overview")]
    assert originals[0] != originals[1]
    for data in originals:
        subprocess.run(["cliphist", "store"], input=data, env=env, check=True)
    keyboard.chord("Super+C")
    wait_for(lambda: visible("quickshell-launcher"), "visual clipboard")
    time.sleep(0.6)
    shot(out).save(captures / "visual-clipboard.png")
    keyboard.chord("Down")
    keyboard.chord("Return")
    wait_for(lambda: not visible("quickshell-launcher"), "clipboard restore")
    restored = subprocess.check_output(
        ["wl-paste", "--no-newline", "--type", "image/png"], env=env, timeout=5
    )
    assert restored == originals[0], "Clipboard restore changed the original screenshot"

    # Exercise both direct screenshot chords with the same real focused window.
    dialog = launch(
        ["zenity", "--info", "--title=Atlas capture fixture", "--text=Window capture target"], "fixture"
    )
    wait_for(lambda: visible("Atlas capture fixture"), "window capture fixture")
    for chord in ("Shift+Print", "Ctrl+Print"):
        keyboard.chord(chord)
        wait_for(
            lambda: visible("quickshell-launcher")
            and cmd("qs", "ipc", "call", "launcher", "status").startswith("capture-result-"),
            chord + " result",
        )
        time.sleep(0.3)
        shot(out).save(captures / (chord + ".png"))
        keyboard.chord("Escape")
        wait_for(lambda: not visible("quickshell-launcher"), chord + " dismissal")
    dialog.terminate()
    dialog.wait(timeout=5)
    if name == "umbriel":
        for n in range(1, 7):
            keyboard.chord(f"Super+{n}")
            destination = f"atlas-{n}" if n < 6 else "ai"
            wait_for(
                lambda: any(
                    w["focused"] and w["output"] == out and w["name"] == destination
                    for w in query("umbriel", "workspaces", "--json")
                ),
                destination,
            )
    # A real encoder fixture gives every nested backend a stoppable file, even
    # when a hardware/portal chooser is unavailable inside a release runner.
    recorder = config / "hypr/scripts/atlas-recorder"
    video = directory / "fixture.mp4"
    launch(
        [
            recorder,
            "run",
            video,
            "ffmpeg",
            "-loglevel",
            "error",
            "-re",
            "-f",
            "lavfi",
            "-i",
            "color=size=320x180:rate=15",
            "-c:v",
            "mpeg4",
            video,
        ],
        "recorder",
    )
    wait_for(lambda: video.exists() and video.stat().st_size, "encoder start")
    keyboard.chord("Print")
    wait_for(lambda: visible("quickshell-launcher"), "capture panel")
    time.sleep(0.5)
    assert cmd("qs", "ipc", "call", "launcher", "status") == "capture-recording"
    shot(out).save(captures / "recording.png")
    keyboard.chord("Escape")
    wait_for(lambda: not visible("quickshell-launcher"), "capture dismissal")
    keyboard.chord("Alt+Print")
    wait_for(lambda: cmd(config / "hypr/scripts/record-toggle.sh", "status") == "idle", "Alt+Print stop")
    assert (
        float(cmd("ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", video))
        > 0
    )
    keyboard.chord("Print")
    wait_for(
        lambda: visible("quickshell-launcher")
        and cmd("qs", "ipc", "call", "launcher", "status") == "capture",
        "idle capture panel after recording stop",
    )
    keyboard.chord("Escape")
    wait_for(lambda: not visible("quickshell-launcher"), "idle panel dismissal")
    print(name + " Alt+Print: recording finalized", flush=True)
    if name == "umbriel":
        scales = {m["scale"] for m in query("umbriel", "outputs", "--json")}
        assert scales == {1, 1.25}, scales
        keyboard.chord("Super+C")
        wait_for(lambda: visible("quickshell-launcher"), "clipboard before output removal")
        removed = out
        cmd("umbriel", "msg", "output-disable", removed)
        out = wait_for(lambda: output() if output() != removed else None, "remaining output")
        wait_for(lambda: visible("quickshell-launcher"), "clipboard recovery on " + out)
        time.sleep(0.6)  # Allow the replacement layer to receive keyboard focus.
        shot(out).save(captures / "output-recovery.png")
        keyboard.chord("Escape")
        wait_for(lambda: not visible("quickshell-launcher"), "recovered clipboard dismissal")
        print(f"{name} clipboard recovered from {removed} onto {out}", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--session", choices=SESSIONS, action="append")
    parser.add_argument("--captures", type=Path, required=True)
    parser.add_argument("--private-bus", action="store_true", help=argparse.SUPPRESS)
    args = parser.parse_args()
    for compositor in args.session or SESSIONS:
        if args.private_bus:
            destination = args.captures.resolve() / compositor
            destination.mkdir(parents=True, exist_ok=True)
            with tempfile.TemporaryDirectory(prefix="as-") as temp, ExitStack() as cleanup:
                stage(compositor, Path(temp), destination, cleanup)
        else:
            with tempfile.TemporaryDirectory(prefix="atlas-test-bus-") as bus_home:
                bus_env = {k: os.environ[k] for k in ("PATH", "LANG") if k in os.environ}
                bus_env.update(
                    ATLAS_TEST_THEME=str(Path.home() / ".local/state/theme"),
                    HOME=bus_home,
                    XDG_RUNTIME_DIR=bus_home,
                    PIPEWIRE_RUNTIME_DIR=bus_home,
                    DBUS_SYSTEM_BUS_ADDRESS=f"unix:path={bus_home}/no-system-bus",
                    PULSE_SERVER=f"unix:{bus_home}/pulse/native",
                )
                bus_config = Path(bus_home) / "bus.conf"
                bus_config.write_text(
                    "<busconfig><type>session</type><listen>unix:tmpdir=/tmp</listen>"
                    '<policy context="default"><allow own="*"/><allow send_destination="*"/>'
                    '<allow receive_sender="*"/></policy></busconfig>'
                )
                subprocess.run(
                    [
                        "dbus-run-session",
                        "--config-file=" + str(bus_config),
                        "--",
                        sys.executable,
                        __file__,
                        "--private-bus",
                        "--session",
                        compositor,
                        "--captures",
                        args.captures,
                    ],
                    check=True,
                    env=bus_env,
                )
