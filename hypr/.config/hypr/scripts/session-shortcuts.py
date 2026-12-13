"""Display the bindings in Atlas's installed native compositor profiles."""
import os
from pathlib import Path
import re
import shlex
import sys
import tomllib


def profile_lines(session, config, parents=()):
    path = config.resolve()
    if path in parents:
        return
    for line in path.read_text().splitlines():
        include = None
        if session == "niri" and line.strip().startswith("include "):
            quoted = re.search(r'"([^"]+)"', line)
            if quoted:
                include = quoted[1]
        elif session == "mango" and line.strip().startswith("source="):
            include = line.split("=", 1)[1].strip()
        if include:
            target = config.parent / Path(include).expanduser()
            if target.is_file():
                yield from profile_lines(session, target, (*parents, path))
        else:
            yield line


def bindings(session, config):
    if session == "umbriel":
        with config.open("rb") as source:
            for chord, entry in tomllib.load(source).get("keybinds", {}).items():
                yield chord, entry if isinstance(entry, str) else entry["action"]
        return
    inside = False
    for line in profile_lines(session, config):
        if session == "mango":
            match = re.match(r"\s*bind[nrlpcs]*\s*=\s*(.*)", line)
            if match:
                mods, key, action = match[1].split(",", 2)
                yield "+".join(p for p in (mods.strip(), key.strip()) if p != "NONE"), action.replace(",", " ", 1)
        else:
            if not inside:
                inside = line.strip() == "binds {"
                continue
            if line.strip() == "}":
                inside = False
                continue
            match = re.match(r"\s*([\w+_-]+)(?:\s+[\w-]+=[^ {]+)*\s*\{\s*([^;{}]+);\s*\}", line)
            if match:
                yield match[1], shlex.join(shlex.split(match[2]))


def describe(action, session):
    args = shlex.split(action)
    if args[:4] == ["spawn", "qs", "ipc", "call"]:
        command = " ".join(args[4:])
        names = {"overview toggle": "Workspace overview", "dashboard toggleMedia": "Media player", "dashboard toggle": "Dashboard",
                 "settings toggle": "Settings", "notifs toggleCentre": "Notification inbox",
                 "launcher toggleMenu": "Main menu", "launcher toggle": "App launcher",
                 "panel toggle audio": "Audio mixer", "lock lock": "Lock screen",
                 "power toggle": "Power menu", "launcher open apps": "App launcher",
                 "launcher open wallpaper": "Wallpaper gallery", "launcher open theme": "Theme picker",
                 "launcher open barorientation": "Bar orientation", "launcher open clipboard": "Clipboard history",
                 "launcher open clipboardwipe": "Clear clipboard history", "launcher open symbols": "Symbol picker",
                 "osd raise": "Raise brightness", "osd lower": "Lower brightness"}
        return "Atlas", names.get(command, command.removeprefix("launcher open ").capitalize())
    if args[0] == "spawn":
        command = " ".join(args[1:])
        if args[1:] == ["atlas-terminal"]:
            return "Applications", "Open terminal"
        if "bar-visibility.sh" in command:
            return "Atlas", "Toggle bar visibility"
        if len(args) > 4 and args[1:4] == ["uwsm", "app", "--"]:
            app = args[4].removesuffix(".desktop")
            return "Applications", "Open " + app.capitalize()
        if args[1:3] == ["wpctl", "set-volume"]:
            return "Audio", "Raise output volume" if any(arg.endswith("%+") for arg in args) else "Lower output volume"
        if args[1:3] == ["wpctl", "set-mute"]:
            return "Audio", "Toggle microphone mute" if "@DEFAULT_AUDIO_SOURCE@" in args else "Toggle output mute"
        if args[1:2] == ["playerctl"]:
            return "Media", {"play-pause": "Play or pause", "next": "Next track", "previous": "Previous track"}.get(args[-1], args[-1])
        return "Applications", command
    names = {"toggleoverview": "Workspace overview", "toggle-overview": "Workspace overview",
             "overview-toggle": "Workspace overview", "view": "Switch to workspace",
             "tag": "Move window to workspace", "killclient": "Close window",
             "togglefullscreen": "Toggle fullscreen", "togglefloating": "Toggle floating",
             "togglemaximizescreen": "Toggle maximized window",
             "focusdir": "Focus window", "move_client": "Move window"}
    return session.title(), " ".join([names.get(args[0], args[0].replace("-", " ").capitalize()), *args[1:]])


def display_chord(chord):
    parts = []
    for key in chord.split("+"):
        if key in ("Super_L", "Super_R"):
            return "Tap left Super" if key == "Super_L" else "Tap right Super"
        if key.lower() in ("mod", "super"):
            key = "Super"
        elif key.islower() or key.isupper():
            key = key.capitalize()
        parts.append(key)
    return "+".join(parts)


session = sys.argv[1]
files = {"niri": "config.kdl", "mango": "config.conf", "umbriel": "config.toml"}
config = Path(os.getenv("XDG_CONFIG_HOME") or Path.home() / ".config") / session / files[session]
for chord, action in bindings(session, config):
    if action.strip():
        group, desc = describe(action, session)
        print(group, display_chord(chord), " ".join(desc.split()), sep="\t")
