#!/usr/bin/env python3
"""Check the optional session installations and user-selectable native layouts in a fresh home."""
import argparse
import json
import os
from pathlib import Path
import re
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
        result = subprocess.run(args, env=env, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        if result.returncode:
            raise AssertionError(f"{args}: {result.stdout}")
        return result.stdout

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
    defaults = {"spacing": "atlas", "borders": "off"}
    assert json.loads(run(helper, session)) == defaults

    theme = home / ".local/state/theme"
    engine = repo / "theme-engine/.config/theme-engine"
    for desktop in sorted(path.stem for path in (engine / "desktops").glob("*.json")):
        stage = home / f"render-{desktop}"
        stage.mkdir()
        (stage / "selection.json").write_text(json.dumps({"desktop": desktop}))
        run(
            "bash", "-c",
            'set -e; STATE_DIR="$1"; export ATLAS_APPEARANCE_PLAN="$2/selection.json"; '
            'source "$3/lib/motion.sh"; theme_engine_render_motion_files "$2"; '
            'python3 "$3/lib/workspace-motion.py" "$2$STATE_DIR"; '
            'mkdir -p "$STATE_DIR"; cp "$2$STATE_DIR/"{niri.kdl,mango-motion.conf,umbriel-motion.toml,umbriel-workspace.glsl} "$STATE_DIR/"',
            "render", theme, stage, engine,
        )
        validate()

    # A saved fragment from the old control can still be read and updated.
    path = home / ".local/state/atlas-shell" / fragment
    path.parent.mkdir(parents=True, exist_ok=True)
    legacy = {"mango": "animation_duration_tag=320",
              "niri": "animations { slowdown 1.3; }",
              "umbriel": "[animation]\nduration_ms = 320"}
    prefix = "//" if session == "niri" else "#"
    path.write_text(prefix + ' Atlas {"spacing":"spacious","borders":"on","speed":"relaxed"}\n'
                    + legacy[session] + "\n")
    assert json.loads(run(helper, session)) == dict(spacing="spacious", borders="on")
    denied = subprocess.run([helper, session, "speed", "quick"], env=env, capture_output=True, text=True)
    assert denied.returncode == 2 and "motion follows the desktop" in denied.stderr
    assert legacy[session] in path.read_text()
    run(helper, session, "spacing", "compact")
    assert json.loads(run(helper, session)) == dict(spacing="compact", borders="on")
    assert legacy[session] not in path.read_text()
    validate()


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
                print(f"{session}: installation, overview binding, all six motion profiles and layout migration passed")
