#!/usr/bin/env python3
"""Check the optional session installations and user-selectable native layouts in a fresh home."""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import time
import tomllib

repo = Path(__file__).resolve().parents[5]
helper = repo / "hypr/.config/hypr/scripts/atlas-window-layout"
profiles = {
    "mango": ("config.conf", "mango-layout.conf", "MANGO_INSTANCE_SIGNATURE", "atlas-wallpaper.service"),
    "niri": ("config.kdl", "niri-layout.kdl", "NIRI_SOCKET", "niri-wallpaper.service"),
    "umbriel": ("config.toml", "umbriel-layout.toml", "UMBRIEL_SOCKET", "atlas-wallpaper.service"),
}


def check_session(session, home, env):
    def run(*args):
        return subprocess.check_output(args, env=env, text=True, stderr=subprocess.STDOUT)

    config_name, fragment, socket, wallpaper = profiles[session]
    (home / ".config/systemd/user").mkdir(parents=True)
    run("stow", "--dir", repo, "--target", home, session)
    run("stow", "--no-folding", "--restow", "--dir", repo, "--target", home, session, "uwsm")
    dropin = home / f".config/systemd/user/wayland-wm@{session}.service.d"
    assert dropin.is_dir() and not dropin.is_symlink(), dropin
    wants = next(line[6:].split() for line in (dropin / "atlas.conf").read_text().splitlines() if line.startswith("Wants="))
    assert {"quickshell.service", wallpaper}.issubset(wants), wants
    assert socket in (home / f".config/uwsm/env-{session}").read_text()
    config = home / ".config" / session / config_name
    text = config.read_text()
    assert fragment in text
    if session == "umbriel":
        binding = tomllib.loads(text)["keybinds"]["Mod+Tab"]["action"]
        assert binding == "spawn qs ipc call overview toggle"
    elif session == "mango":
        assert "bindn=SUPER,Tab,spawn,qs ipc call overview toggle" in text.splitlines()
    else:
        assert 'Mod+Tab repeat=false { spawn "qs" "ipc" "call" "overview" "toggle"; }' in text

    def validate():
        if session == "mango":
            run("mango", "-p", "-c", config)
        elif session == "niri":
            run("niri", "validate", "-c", config)
        else:
            run("umbriel", "config", "validate", "-c", config)

    # A missing named destination otherwise silently lands on the last dynamic
    # workspace. Check the names together with both keyboard actions.
    names = [f"atlas-{n}" for n in range(1, 10)] + ["ai"]
    if session == "umbriel":
        config_data = tomllib.loads(text)
        assert [ws["name"] for ws in config_data["workspace"]] == names[:5] + ["ai"]
    if session == "mango":
        assert "tag_num=10" in text.splitlines()
    for i, name in enumerate(names, 1):
        digit = i % 10
        if session == "niri":
            assert f'workspace "{name}"' in text.splitlines()
            assert f'Mod+{digit} {{ focus-workspace "{name}"; }}' in text
            assert f'Mod+Shift+{digit} {{ move-column-to-workspace "{name}"; }}' in text
        elif session == "umbriel":
            if digit in (7, 8, 9):
                assert f"Mod+{digit}" not in config_data["keybinds"]
                assert f"Mod+Shift+{digit}" not in config_data["keybinds"]
                continue
            destination = "ai" if digit in (0, 6) else name
            assert config_data["keybinds"][f"Mod+{digit}"] == f"workspace-switch {destination}"
            assert config_data["keybinds"][f"Mod+Shift+{digit}"] == f"window-move-to-workspace {destination}"
        else:
            assert f"bindn=SUPER,{digit},view,{i}" in text.splitlines()
            assert f"bindn=SUPER+SHIFT,{digit},tag,{i}" in text.splitlines()

    validate()
    defaults = {"spacing": "atlas", "borders": "off", "speed": "quick"}
    assert json.loads(run(helper, session)) == defaults
    for style, (spacing, speed, borders) in zip(("atlas", "smooth", "elastic"), (("compact", "standard", "on"), ("spacious", "relaxed", "off"), ("atlas", "quick", "off")), strict=True):
        extension = config.suffix
        theme = home / ".local/state/theme"
        theme.mkdir(parents=True, exist_ok=True)
        filename = "niri.kdl" if session == "niri" else f"{session}-motion{extension}"
        source = repo / f"theme-engine/.config/theme-engine/{session}-motion/{style}{extension}"
        shutil.copyfile(source, theme / filename)
        for key, value in (("spacing", spacing), ("speed", speed), ("borders", borders)):
            run(helper, session, key, value)
        assert json.loads(run(helper, session)) == dict(spacing=spacing, speed=speed, borders=borders)
        validate()
        native = (home / ".local/state/atlas-shell" / fragment).read_text()
        outer = {"atlas": 20, "compact": 12, "spacious": 28}[spacing]
        duration = {"quick": 180, "standard": 250, "relaxed": 320}[speed]
        border_width = 2 if borders == "on" else 0
        if session == "umbriel":
            values = tomllib.loads(native)
            assert values["animation"]["duration_ms"] == duration
            assert all(values["layout"]["gap"] + pad == outer for pad in values["layout"]["struts"].values())
            assert values["appearance"]["border_width"] == border_width
        elif session == "mango":
            assert f"border_px={border_width}" in native.splitlines()
            assert all(f"animation_duration_{effect}={duration}" in native.splitlines() for effect in ("move", "open", "tag"))
            for axis in ("horizontal", "vertical"):
                assert f"gap_outer_{axis}={outer}" in native.splitlines()
        else:
            slowdown = {"quick": 0.8, "standard": 1.0, "relaxed": 1.3}[speed]
            assert f"slowdown {slowdown};" in native
            assert f"border {{ {borders}; width 2; }}" in native
            half = outer // 2
            assert f"gaps {half}" in native
            assert all(f"{edge} {half};" in native for edge in ("left", "right", "top", "bottom"))


def live_overview():
    desktops = os.environ.get("XDG_CURRENT_DESKTOP", "").lower().split(":")
    session = next((name for name in profiles if name in desktops), None)
    if not session:
        raise SystemExit("--live needs an Atlas Mango, Niri or Umbriel session")

    def call(*args):
        return subprocess.check_output(args, text=True, timeout=5).strip()

    def query(*args):
        return json.loads(call(*args))

    if session == "mango":
        monitor = next(m for m in query("mmsg", "get", "all-monitors")["monitors"] if m["active"])
        spaces = monitor["tags"]
        expected_windows = sum(tag["client_count"] for tag in spaces)
    elif session == "niri":
        spaces = query("niri", "msg", "-j", "workspaces")
        output = next(w["output"] for w in spaces if w["is_focused"])
        spaces = [w for w in spaces if w["output"] == output]
        ids = {w["id"] for w in spaces}
        expected_windows = sum(w["workspace_id"] in ids for w in query("niri", "msg", "-j", "windows"))
    else:
        spaces = query("umbriel", "workspaces", "--json")
        output = next(w["output"] for w in spaces if w["focused"])
        spaces = [w for w in spaces if w["output"] == output]
        ids = {w["id"] for w in spaces}
        expected_windows = sum(w["workspace"] in ids for w in query("umbriel", "windows", "--json"))
    ipc = ("qs", "ipc", "call", "overview")
    opened_here = call(*ipc, "status").startswith("active=false")
    if opened_here:
        call(*ipc, "toggle")
    try:
        for _ in range(30):
            status = call(*ipc, "status")
            match = re.search(r"active=true tiles=(\d+) windows=(\d+) withContent=(\d+)", status)
            if match and list(map(int, match.groups())) == [len(spaces), expected_windows, expected_windows]:
                print(f"{session}: {status}")
                return
            time.sleep(.05)
        raise AssertionError(f"Expected {len(spaces)} workspaces and {expected_windows} window entries, got {status}")
    finally:
        if opened_here and call(*ipc, "status").startswith("active=true"):
            call(*ipc, "toggle")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--live", action="store_true", help="briefly open the overview and compare it with compositor IPC")
    if parser.parse_args().live:
        live_overview()
    else:
        for session in profiles:
            with tempfile.TemporaryDirectory(prefix=f"atlas-{session}-") as folder:
                home = Path(folder)
                env = {"HOME": folder, "PATH": os.environ["PATH"], "XDG_CONFIG_HOME": str(home / ".config")}
                check_session(session, home, env)
                print(f"{session}: installation, overview binding, defaults and three native layouts passed")
