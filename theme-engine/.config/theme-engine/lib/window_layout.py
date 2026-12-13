"""Layout preferences owned by Atlas for the optional compositors."""
import json
from pathlib import Path

EXTENSIONS = {"mango": "conf", "niri": "kdl", "umbriel": "toml"}
SPACING = {"compact": 12, "atlas": 20, "spacious": 28}
OPTIONS = {"spacing": SPACING, "borders": ("on", "off")}
DEFAULT = {"spacing": "atlas", "borders": "off"}
LEGACY_SPEEDS = {"quick": 180, "standard": 250, "relaxed": 320}


def layout_path(session):
    return Path.home() / f".local/state/atlas-shell/{session}-layout.{EXTENSIONS[session]}"


def header(session):
    return ("//" if session == "niri" else "#") + " Atlas "


def read_settings(session, text):
    prefix = header(session)
    first_line = text.splitlines()[0] if text else ""
    if not first_line.startswith(prefix):
        raise ValueError(f"unrecognized Atlas settings header in {layout_path(session)}")
    values = json.loads(first_line[len(prefix):])
    if not isinstance(values, dict):
        raise ValueError(f"invalid Atlas settings in {layout_path(session)}")
    speed = values.pop("speed", None)
    if (values.keys() != OPTIONS.keys()
            or any(not isinstance(values[key], str) or values[key] not in options
                   for key, options in OPTIONS.items())):
        raise ValueError(f"invalid Atlas settings in {layout_path(session)}")
    return values, speed


def render(session, values):
    outer = SPACING[values["spacing"]]
    gap = outer // 2
    width = 2 if values["borders"] == "on" else 0
    prefix = header(session) + json.dumps(values) + "\n"
    if session == "mango":
        return prefix + (f"gap_outer_horizontal={outer}\ngap_outer_vertical={outer}\n"
                         f"gap_inner_horizontal={gap}\ngap_inner_vertical={gap}\n"
                         f"scroller_structs={outer}\nborder_px={width}\n")
    if session == "niri":
        return prefix + (f"layout {{\n    gaps {gap}\n"
                         f"    struts {{ left {gap}; right {gap}; top {gap}; bottom {gap}; }}\n"
                         f'    border {{ {values["borders"]}; width 2; }}\n}}\n')
    return prefix + (f"[appearance]\nborder_width = {width}\nouter_border_width = 0\n"
                     f"[layout]\ngap = {gap}\n[layout.struts]\nleft = {gap}\nright = {gap}\n"
                     f"top = {gap}\nbottom = {gap}\n")


def migrate(session, text):
    if not text.startswith(header(session)):
        return text
    values, speed = read_settings(session, text)
    if not isinstance(speed, str) or speed not in LEGACY_SPEEDS:
        return text

    _, _, body = text.partition("\n")
    duration = LEGACY_SPEEDS[speed]
    if session == "niri":
        slowdown = {"quick": 0.8, "standard": 1.0, "relaxed": 1.3}[speed]
        body = body.replace(f"animations {{ slowdown {slowdown}; }}\n", "", 1)
    elif session == "mango":
        for effect in ("move", "open", "tag"):
            body = body.replace(f"animation_duration_{effect}={duration}\n", "", 1)
    else:
        body = body.replace(f"[animation]\nduration_ms = {duration}\n", "", 1)
    return header(session) + json.dumps(values) + "\n" + body
