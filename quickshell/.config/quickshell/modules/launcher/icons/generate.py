#!/usr/bin/env python3
"""Render the AI menu artwork from the bundled marks with librsvg."""

from pathlib import Path
import subprocess
from xml.etree import ElementTree as ET


DIRECTORY = Path(__file__).resolve().parent
SVG = "{http://www.w3.org/2000/svg}"
ACCENTS = {
    "claude-color": ("#a2432e", "#ffad83"),
    "openai": ("#17614e", "#a4f4d2"),
    "gemini-color": ("#315bb9", "#aad8ff"),
    "perplexity-color": ("#176777", "#84ebf2"),
    "claudecode-color": ("#913450", "#ffb4b7"),
    "ollama": ("#4d5084", "#ded5ff"),
    "comfyui-color": ("#4c5a0d", "#eff983"),
    "open-comfyui": ("#4c5a0d", "#eff983"),
    "civitai-color": ("#233faf", "#a3c1ff"),
    "models-folder": ("#8d531e", "#ffc778"),
    "stop-comfyui": ("#8d2938", "#ffc4c8"),
    "ai-workspace": ("#5c4179", "#ead5ff"),
    "ai-menu": ("#385679", "#c8e6ff"),
}
SYMBOLS = {
    "ai-menu": "M12 3l5 2.9v5.2L12 14l-5-2.9V5.9L12 3zm0 2.3L9 7v3l3 1.7 3-1.7V7l-3-1.7z"
               "M5 12l5 2.9v5.2L5 23l-5-2.9v-5.2L5 12zm0 2.3L2 16v3l3 1.7 3-1.7v-3l-3-1.7z"
               "M19 12l5 2.9v5.2L19 23l-5-2.9v-5.2l5-2.9zm0 2.3L16 16v3l3 1.7 3-1.7v-3l-3-1.7z",
    "ai-workspace": "M13.5 1l2.1 5.9 5.9 2.1-5.9 2.1-2.1 5.9-2.1-5.9-5.9-2.1 5.9-2.1L13.5 1z"
                    "M5 12l1.4 4.1 4.1 1.4-4.1 1.4L5 23l-1.4-4.1-4.1-1.4 4.1-1.4L5 12z"
                    "M21 14l.8 2.2 2.2.8-2.2.8L21 20l-.8-2.2-2.2-.8 2.2-.8L21 14z",
    "models-folder": "M3 3h7l2.5 3H21a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H3a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z"
                     "M5 10v2h14v-2H5zm0 4v2h9v-2H5z",
    "stop-comfyui": "M8 1h8l7 7v8l-7 7H8l-7-7V8l7-7zm0 7v8h8V8H8z",
}


def mix(first, second, fraction):
    rgb = (
        round(int(first[i:i + 2], 16) * (1 - fraction) + int(second[i:i + 2], 16) * fraction)
        for i in (1, 3, 5)
    )
    return "#" + "".join(f"{value:02x}" for value in rgb)


def gradient(name, top, bottom):
    return (f'<linearGradient id="{name}" x2="0" y2="1">'
            f'<stop stop-color="{top}"/><stop offset="1" stop-color="{bottom}"/></linearGradient>')


def source_mark(name, bright, cutout, paper):
    if name in SYMBOLS:
        return f'<path fill="url(#symbol)" fill-rule="evenodd" d="{SYMBOLS[name]}"/>'
    brand = "comfyui-color" if name == "open-comfyui" else name
    tree = ET.parse(DIRECTORY / f"marks/{brand}.svg")
    paths = tree.findall(f".//{SVG}path")
    if brand == "civitai-color":
        for path, color in zip(paths, ("url(#symbol)", cutout, bright), strict=True):
            path.set("fill", color)
    elif brand == "gemini-color":
        paths[0].set("fill", "url(#symbol)")
        for stop in tree.iter(f"{SVG}stop"):
            original = stop.get("stop-color")
            stop.set("stop-color", mix(bright, original, 0.06 if paper else 0.35))
    else:
        for path in paths:
            path.set("fill", "url(#symbol)")
    return "".join(ET.tostring(child, encoding="unicode") for child in tree.getroot()
                   if child.tag != f"{SVG}title")


def atlas(deep, pale):
    face = mix("#242036", deep, 0.28)
    rim = "#98dbc9"
    panel = f"""
        <path d="M5 1h14l4 4v14l-4 4H5l-4-4V5z" fill="url(#face)" stroke="#51466d"/>
        <path d="M2 9V5l3-3h6m11 13v4l-3 3h-6" fill="none" stroke="{rim}" stroke-width=".95"/>
        <path d="M16 2h3l3 3m-20 14 3 3h3" fill="none" stroke="#bc9ce6" stroke-width=".75"/>
        <path d="M3 18v-5m18-7v5" fill="none" stroke="{pale}" stroke-opacity=".53" stroke-width=".7"/>
    """
    return panel, face, "#161120", mix(pale, "#ffffff", 0.22), pale, 17.6


def pixel_quest(deep, pale):
    panel = """
        <g shape-rendering="crispEdges">
          <path d="M4 0h16v2h2v2h2v16h-2v2h-2v2H4v-2H2v-2H0V4h2V2h2z" fill="#191d16"/>
          <path d="M4 1h16v2h2v17h-2v2H4v-2H2V4h2z" fill="#6d4b2e"/>
          <path d="M5 3h14v1h2v16h-2v1H5v-1H3V5h2z" fill="#2b2c1b"/>
          <path d="M4 2h15v1H4zm-2 2h1v10H2zm18 16h1v1h-1z" fill="#efcc78"/>
          <path d="M5 22h14v1H5zm17-11h1v8h-1z" fill="#3a2519"/>
        </g>
    """
    return panel, "#322b1d", "#25281c", pale, mix(pale, deep, 0.19), 17.4


def home_computer(deep, pale):
    bezel = mix("#b5a982", pale, 0.13)
    panel = f"""
        <path d="M1 1h22v22H1z" fill="{bezel}" stroke="#423d31"/>
        <path d="M2 22V2h20" fill="none" stroke="#fff2ca"/>
        <path d="M3 21h18V3" fill="none" stroke="#6e6651"/>
        <path d="M4 4h16v15.5H4z" fill="url(#face)" stroke="#343d35"/>
        <path d="M4.5 4.5h15v2m-15 11v1.5h15" fill="none" stroke="#556f5b" stroke-width=".7"/>
        <path d="M5 20h4m6 0h3" fill="none" stroke="#736b55" stroke-width=".65"/>
    """
    phosphor = mix(pale, "#cbe391", 0.52)
    return panel, "#253c31", "#101e18", phosphor, mix(phosphor, "#c4dc82", 0.35), 14.4


def windows(deep, pale):
    face = mix(deep, "#93bcff", 0.20)
    panel = f"""
        <rect x="2.6" y="1.1" width="19.4" height="21.4" rx="4" fill="{deep}"/>
        <rect x="1.0" y="2.4" width="21" height="19.8" rx="4" fill="url(#face)" stroke="{pale}" stroke-opacity=".5" stroke-width=".65"/>
        <path d="M5 3h12.4c2.2 0 3.8 1.5 3.8 3.8V8L3 14.8V7.1C3 4.8 3.9 3 5 3z"
              fill="#e8f5ff" fill-opacity=".2"/>
        <path d="M3.3 19.5c1 1.2 2.1 1.7 4 1.7h11" fill="none" stroke="{pale}" stroke-opacity=".58" stroke-width=".6"/>
    """
    return panel, face, mix(deep, "#131a45", 0.37), mix(pale, "#ffffff", 0.59), pale, 16.7


def macos(deep, pale):
    panel = """
        <path d="M12 .6C21.8.6 23.2 2 23.2 12s-1.4 11.4-11.2 11.4S.8 22 .8 12 2.2.6 12 .6z"
              fill="url(#face)" stroke="#263449" stroke-width=".65"/>
        <path d="M2.1 8.7C2.2 3.2 4 1.6 12 1.6s9.8 1.6 9.9 7.1c-5 2.4-14.8 2.4-19.8 0z"
              fill="#fff" opacity=".30"/>
        <path d="M3.4 19.7c1 1.4 2.7 2.1 8.6 2.1s7.6-.7 8.6-2.1" fill="none" stroke="#fff" opacity=".45" stroke-width=".7"/>
    """
    return panel, mix(pale, "#ffffff", 0.69), mix(pale, deep, 0.29), deep, mix(deep, "#1c213e", .32), 16


def paper(deep, pale, ink=False):
    sheet, fold, edge = ("#202821", "#374339", "#8f9e86") if ink else ("#f7edd4", "#e6d3a6", "#91826b")
    panel = f"""
        <path d="M3 2h14l4 4v16H3z" fill="{sheet}" stroke="{edge}" stroke-width=".8"/>
        <path d="M17 2v4h4z" fill="{fold}" stroke="{edge}" stroke-width=".65" stroke-linejoin="round"/>
        <path d="M5.7 4v15.8m1 1.2h11.5" fill="none" stroke="{edge}" stroke-opacity=".35" stroke-width=".5"/>
    """
    pigment = mix(pale, "#f1ecd2", .70) if ink else mix(deep, "#292822", .69)
    return panel, sheet, sheet, pigment, pigment, 15.2


STYLES = {
    "atlas": atlas, "pixel-quest": pixel_quest, "home-computer": home_computer,
    "windows": windows, "macos": macos, "paper": paper,
    "ink": lambda deep, pale: paper(deep, pale, ink=True),
}


def artwork(style, name, frame):
    deep, pale = ACCENTS[name]
    panel, face_top, face_bottom, symbol_top, symbol_bottom, glyph_size = frame(deep, pale)
    offset = (24 - glyph_size) / 2
    is_paper = style in ("paper", "ink")
    x = offset - .6 if name == "open-comfyui" else offset
    y = x + 1 if is_paper else x
    layer = source_mark(name, symbol_top, face_bottom, is_paper)
    badge = ""
    if name == "open-comfyui":
        badge = (f'<path d="M14 14h9v9h-9z" fill="{face_bottom}" stroke="{symbol_top}" stroke-width=".8"/>'
                 f'<path d="M16 21l5-5m-4 0h4v4" fill="none" stroke="{symbol_top}" '
                 'stroke-width="1.25" stroke-linecap="round" stroke-linejoin="round"/>')
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">
        <defs>{gradient("face", face_top, face_bottom)}{gradient("symbol", symbol_top, symbol_bottom)}</defs>
        {panel}
        <g transform="translate({x:g} {y:g}) scale({glyph_size / 24:g})">{layer}</g>
        {badge}
    </svg>"""


def main():
    for style, frame in STYLES.items():
        destination = DIRECTORY / "themed" / style
        destination.mkdir(parents=True, exist_ok=True)
        size = 24 if style == "pixel-quest" else 96
        for name in ACCENTS:
            subprocess.run(
                ["rsvg-convert", "-w", str(size), "-h", str(size), "-o", destination / f"{name}.png"],
                input=artwork(style, name, frame).encode(), check=True,
            )


if __name__ == "__main__":
    main()
