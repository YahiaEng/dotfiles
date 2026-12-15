#!/usr/bin/env python3
"""Draw brand glyphs for the launcher's symbol families. QML supplies the ink."""

from pathlib import Path
import subprocess
from xml.etree import ElementTree


ROOT = Path(__file__).resolve().parent

# Draw on the same square steps as the Pixelarticons used by ShellTile.
PIXELS = {
    "claude-color": """
.....##.....##....
..##.##....##..##.
..###.##...##.##..
...##.##..##.##...
....##.#####.##...
##..##########..##
####.########.####
..##############..
....##########....
....##########....
..##############..
####.########.####
##..##########..##
....##.#####.##...
...##.##..##.##...
..##..##...##.###.
.##..##....##..##.
.....##.....##....
""",
    "openai": """
.....######.......
....###..#####....
...##...###..###..
...##..###....##..
.####.##..##...##.
.####.##.########.
##.##.####...####.
##.##.##...##..##.
##.##.##...###..##
##..###...##.##.##
.##..##...##.##.##
.####...####.##.##
.########.##.####.
.##...##..##.####.
..##....###..##...
..###..###...##...
....#####..###....
.......######.....
""",
    "gemini-color": """
........##........
........##........
.......####.......
.......####.......
......######......
.....###..###.....
....###....###....
..####......####..
####..........####
####..........####
..####......####..
....###....###....
.....###..###.....
......######......
.......####.......
.......####.......
........##........
........##........
""",
    "perplexity-color": """
..##....##....##..
..###...##...###..
..####..##..####..
..##.##.##.##.##..
..##..######..##..
##################
##################
##....######....##
##...##.##.##...##
##..##..##..##..##
##.##...##...##.##
####....##....####
####...####...####
..##..######..##..
..##.##.##.##.##..
..####..##..####..
..###...##...###..
..##....##....##..
""",
    "claudecode-color": """
..##############..
..##############..
..##############..
..##..######..##..
..##..######..##..
..##..######..##..
##################
##################
..##############..
..##############..
...##.##..##.##...
...##.##..##.##...
""",
    "ollama": """
..###......###..
.##.##....##.##.
.##.##....##.##.
.##..######..##.
..##........##..
..##........##..
.##..........##.
.##..##..##..##.
.##..........##.
..##..####..##..
..##.######.##..
..##.##..##.##..
..##..####..##..
.##..........##.
.##..........##.
""",
    "comfyui-color": """
.......##########
.......##########
......##########.
......##########.
..##############.
..#######........
.#######.........
.#######.........
.#######.........
#######..........
#######..........
#######..........
...###########...
...###########...
..############...
..###########....
..###########....
""",
    "civitai-color": """
.......####.......
.....########.....
...####....####...
.####........####.
.##....####....##.
.##..########..##.
.##..##....##..##.
.##..##........##.
.##..##........##.
.##..##....##..##.
.##..########..##.
.##....####....##.
.####........####.
...####....####...
.....########.....
.......####.......
""",
}


def sprite(name):
    rows = PIXELS[name].split()
    x = (20 - len(rows[0])) // 2
    y = (20 - len(rows)) // 2
    return "".join(f'<rect x="{x+i}" y="{y+j}" width="1" height="1"/>'
                   for j, row in enumerate(rows) for i, cell in enumerate(row) if cell == "#")


def original(name):
    tree = ElementTree.parse(ROOT / "marks" / f"{name}.svg")
    return tree.find("{*}path").get("d")


def glyph(name, style):
    sharp = style == "windows"
    outlined = style == "macos"
    pen = style == "paper"
    cap = "square" if sharp else "round"
    join = "miter" if sharp else "round"
    weight = {"atlas": 2, "windows": 1.8, "paper": 1.55, "macos": 1.65}[style]

    def line(path, width=weight):
        return (f'<path d="{path}" fill="none" stroke="black" stroke-width="{width}" '
                f'stroke-linecap="{cap}" stroke-linejoin="{join}"/>')

    def solid(path):
        return f'<path d="{path}" fill-rule="evenodd"/>'

    if name == "claude-color":
        rays = []
        for index, length in enumerate((10, 9, 10, 9.5, 10, 8, 10, 9, 10, 9, 10, 9.5)):
            ray = line(f"M12 9V{12-length}", weight + .25)
            if pen:
                ray = solid(f"M10.85 10L11.5 {12-length} 12.5 {12-length} 13.15 10Z")
            rays.append(f'<g transform="rotate({index*30+13} 12 12)">{ray}</g>')
        center = line("M12 9a3 3 0 1 1 0 6 3 3 0 1 1 0-6Z") if outlined else '<circle cx="12" cy="12" r="3.7"/>'
        return center + "".join(rays)
    if name == "gemini-color":
        shape = "M12 1L15 9 23 12 15 15 12 23 9 15 1 12 9 9Z" if sharp else original(name)
        if outlined:
            return f'<g transform="translate(1 1) scale(.917)">{line(shape)}</g>'
        if pen:
            return solid(shape + "M12 5Q13 10 19 12H12V19Q11 14 5 12H12Z")
        return solid(shape)
    if name == "perplexity-color":
        return line("M12 2V22M3 9H21V16H19M5 16H3V9M5 9V2L19 15V22L12 16 5 22V15L19 2V9",
                    weight * .81)
    if name == "claudecode-color":
        if outlined:
            return line("M4 6H20V16H4ZM2 11V14M22 11V14M7 10V12M17 10V12M6 16V19M9 16V19M15 16V19M18 16V19")
        if sharp:
            return solid(original(name))
        body = "M5 5H19Q21 5 21 7V16H3V7Q3 5 5 5ZM6 9V12H8V9ZM16 9V12H18V9Z"
        return solid(body) + line("M2 11V14M22 11V14M6 16V19M9 16V19M15 16V19M18 16V19")
    if name == "comfyui-color":
        if sharp:
            return solid("M10 1H23L21 8H11L9 16H18L16 23H4L5 19H1L5 6H9Z")
        if outlined or pen:
            return f'<g transform="translate(1 1) scale(.917)">{line(original(name))}</g>'
        return solid(original(name))
    if name == "civitai-color":
        return line("M12 2L21 7V17L12 22 3 17V7Z", weight + .4) + line("M15 10L12 8 8.5 10V14L12 16 15 14")
    # Keep the interwoven knot and llama's fine facial details intact.
    shape = original(name)
    stroke = .36 if name == "ollama" else .12
    if pen:
        stroke = 0
    return f'<path d="{shape}" stroke="black" stroke-width="{stroke}" fill-rule="evenodd"/>'


def main():
    for style in ("pixel-quest", "atlas", "macos", "windows", "paper"):
        destination = ROOT / "themed" / style
        destination.mkdir(parents=True, exist_ok=True)
        pixel = style == "pixel-quest"
        grid, size = (20, 20) if pixel else (24, 96)
        for name in PIXELS:
            drawing = sprite(name) if pixel else glyph(name, style)
            svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {grid} {grid}">{drawing}</svg>'
            subprocess.run(
                ["rsvg-convert", "-w", str(size), "-h", str(size), "-o", destination / f"{name}.png"],
                input=svg.encode(), check=True,
            )


if __name__ == "__main__":
    main()
