"""Write Foot's native configuration from the resolved terminal palette."""
import json
import re
from pathlib import Path
import sys

output = Path(sys.argv[1])
palette_dir = Path(sys.argv[2]) if len(sys.argv) > 2 else output
with (output / "appearance.json").open() as snapshot:
    fonts = json.load(snapshot)["profile"]["fonts"]

settings = {}
for line in (palette_dir / "kitty.conf").read_text().splitlines():
    words = line.split(maxsplit=1)
    if len(words) == 2 and not words[0].startswith("#"):
        settings[words[0]] = words[1].split()[0]


def rgb(key):
    value = settings[key]
    if not re.fullmatch(r"#[0-9a-fA-F]{6}", value):
        raise ValueError(f"Invalid terminal color for {key}")
    return value[1:]


family = fonts["mono"]
size = float(fonts.get("kittySize") or 12)
if not family or any(char in family for char in "\r\n\x00") or not 0 < size < 100:
    raise ValueError("Invalid terminal font")
alpha = float(settings.get("background_opacity", 0.88))
if not 0 <= alpha <= 1:
    raise ValueError("Invalid terminal opacity")
lines = ["[main]", f"font={family}:size={size:g}", "", "[colors-dark]",
         f"foreground={rgb('foreground')}", f"background={rgb('background')}", f"alpha={alpha:g}",
         f"cursor={rgb('cursor_text_color') if 'cursor_text_color' in settings else rgb('background')} {rgb('cursor')}",
         f"selection-foreground={rgb('selection_foreground')}",
         f"selection-background={rgb('selection_background')}"]
for index in range(16):
    key = f"regular{index}" if index < 8 else f"bright{index - 8}"
    lines.append(f"{key}={rgb(f'color{index}')}")
(output / "foot-appearance.ini").write_text("\n".join(lines) + "\n")
