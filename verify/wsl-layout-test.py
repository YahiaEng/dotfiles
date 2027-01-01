#!/usr/bin/env python3
"""Exercise Weaselway position rules without moving a connected output."""
import runpy
from pathlib import Path

layout = runpy.run_path(str(Path(__file__).resolve().parents[1] / "wsl/display-layout.py"))
Display = layout["Display"]


def check(displays, expected):
    positions = layout["logical_layout"](displays)
    rules = layout["monitor_positions"](displays, positions)
    assert rules == expected, (rules, expected)
    for i, rule in enumerate(rules):
        if not rule.startswith("auto-"):
            continue
        other = displays[1 - i]
        left, top = positions[1 - i]
        for width, height in [(800, 500), (1920, 1200), (other.logical_width, other.logical_height)]:
            x, y = (0, top + height) if rule == "auto-down" else (left + width, 0)
            assert x >= left + width or y >= top + height
        assert (x, y) == positions[i]


laptop = Display(0, 0, 1920, 1200, 120)
above = Display(1, -1080, 1920, 1080, 120)
right = Display(1920, 0, 1920, 1080, 120)
check([laptop], ["0x0"])
check([laptop, above], ["auto-down", "1x0"])
check([above, laptop], ["1x0", "auto-down"])
check([laptop, right], ["0x0", "auto-right"])
check([Display(0, 0, 2400, 1500, 150), Display(2400, 0, 2400, 1500, 150)], ["0x0", "auto-right"])
check([laptop, Display(1920, 60, 1920, 1080, 120)], ["0x0", "1920x60"])
check([laptop, Display(0, 1220, 1920, 1080, 120)], ["0x0", "0x1220"])
check([laptop, above, right], ["0x1080", "1x0", "1920x1080"])
print("WSL display layout checks passed")
