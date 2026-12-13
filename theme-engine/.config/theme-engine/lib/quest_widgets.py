"""Render the Kvantum theme and change only its selected theme key."""
from pathlib import Path
import os
import re
import tempfile

DIRECTORY = Path.home() / ".config/Kvantum"
CHOOSER = DIRECTORY / "kvantum.kvconfig"


def choose(value=None, *, write=False, path=CHOOSER):
    text = path.read_text() if path.exists() else ""
    general = re.search(r"(?ms)^\[General\][^\n]*\n(?P<body>.*?)(?=^\[|\Z)", text)
    body = general["body"] if general else ""
    key = re.compile(r"(?m)^theme\s*=.*(?:\n|$)")
    match = key.search(body)
    current = match[0].split("=", 1)[1].strip() if match else None
    if not write or value == current:
        return current
    replacement = f"theme={value}\n" if value else ""
    if general:
        new_body = key.sub(lambda _: replacement, body, count=1) if match else replacement + body
        text = text[:general.start("body")] + new_body + text[general.end("body"):]
    else:
        text = "[General]\n" + replacement + text
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as f:
        f.write(text)
    os.replace(f.name, path)


def render(out, colors):
    theme = out / "AtlasPixel"
    theme.mkdir(exist_ok=True)
    settings = ["[%General]", "author=Atlas", "animate_states=false", "composite=false",
                "scroll_width=14", "check_size=16", "", "[GeneralColors]"]
    for key, role in {"window":"surface", "base":"surfaceContainerLow", "alt.base":"surfaceVariant",
            "button":"surfaceContainerHigh", "light":"surfaceBright", "mid":"outline",
            "dark":"surfaceDim", "text":"onSurface", "window.text":"onSurface",
            "button.text":"onSurface", "highlight":"primary", "highlight.text":"onPrimary",
            "link":"secondary", "disabled.text":"onSurfaceVariant"}.items():
        settings.append(f"{key}.color={colors[role]}")
    settings += ["", "[PanelButtonCommand]", "interior=true", "frame=true", "interior.element=quest",
                 "frame.element=quest", "frame.top=3", "frame.left=3", "frame.bottom=3", "frame.right=3",
                 "text.margin=4", f"text.normal.color={colors['onSurface']}"]
    for section in ("PanelButtonTool", "LineEdit", "Tab", "GenericFrame", "Menu"):
        settings.extend(("", f"[{section}]", "inherits=PanelButtonCommand"))
    (theme / "AtlasPixel.kvconfig").write_text("\n".join(settings) + "\n")
    svg = ['<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24">']
    for state in ("normal", "focused", "pressed", "toggled", "disabled"):
        accent = colors["primary" if state in ("focused", "toggled") else "outline"]
        fill = colors["surfaceVariant" if state in ("pressed", "toggled") else "surfaceContainerHigh"]
        for part, color in {"":fill, "-top":accent, "-left":accent, "-topleft":accent,
                "-bottom":colors["surfaceDim"], "-right":colors["surfaceDim"], "-bottomright":colors["surfaceDim"],
                "-topright":accent, "-bottomleft":accent}.items():
            svg.append(f'<rect id="quest-{state}{part}" width="6" height="6" fill="{color}"/>')
    (theme / "AtlasPixel.svg").write_text("".join(svg) + "</svg>\n")
