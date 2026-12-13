"""Resolve each appearance font to an installed family before rendering."""
import os
import re
import subprocess
import sys
from pathlib import Path


def font_query(*args):
    return subprocess.check_output(args, text=True).strip()


def resolve(fonts, desktop):
    families = {}
    for row in font_query("fc-list", "-f", "%{family}\n").splitlines():
        for name in row.split(","):
            families[name.casefold()] = name

    roles = dict(fonts)
    generic = {"ui": "sans-serif", "heading": "sans-serif", "mono": "monospace",
               "readout": "monospace", "symbol": "sans-serif"}
    if "body" in fonts:
        generic["body"] = "sans-serif"
    preferred = {
        "sans-serif": ("Adwaita Sans", "Noto Sans", "DejaVu Sans", "Liberation Sans"),
        "serif": ("Liberation Serif", "Noto Serif", "DejaVu Serif"),
        "monospace": ("DejaVu Sans Mono", "Liberation Mono", "Noto Sans Mono"),
    }
    if desktop == "paper":
        generic["heading"] = "serif"
    fallbacks = {}
    bundled = {}
    for role, default in generic.items():
        requested = fonts[role]
        installed = families.get(requested.casefold())
        if role == "heading" and desktop == "paper":
            config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
            file = config / "quickshell/assets/paper/EBGaramond-Medium.ttf"
            if file.is_file():
                face = font_query("fc-scan", "-f", "%{family}", str(file)).split(",")[0]
                if face.casefold() == requested.casefold():
                    installed = face
                    bundled[role] = "paper/EBGaramond-Medium.ttf"
        if installed is None:
            candidates = preferred[default]
            if role == "symbol":
                candidates = ("Material Symbols Rounded", "Material Symbols Sharp", "Material Symbols Outlined") + candidates
            installed = next((families[name.casefold()] for name in candidates if name.casefold() in families), None)
        if installed is None:
            installed = font_query("fc-match", "-f", "%{family}", default).split(",")[0]
        if not installed or re.search(r"[\x00-\x1f\x7f]", installed):
            raise ValueError(f"no usable font for the {role} role")
        roles[role] = installed
        if installed.casefold() != requested.casefold():
            fallbacks[role] = {"requested": requested, "selected": installed}
            print(f"theme-apply: {role} font {requested!r} unavailable, using {installed!r}", file=sys.stderr)
    if "body" not in fonts:
        roles["body"] = roles["ui"]
        if "ui" in fallbacks:
            fallbacks["body"] = fallbacks["ui"]
    return {"fonts": roles, "fontFallbacks": fallbacks, "fontAssets": bundled}
