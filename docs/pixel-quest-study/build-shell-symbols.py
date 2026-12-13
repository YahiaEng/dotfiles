#!/usr/bin/env python3
"""Compile the study's device artwork into the shell's outline icon font.

Run with fonttools and shapely installed after changing the device paths.
"""
import re
from pathlib import Path

from fontTools.pens.recordingPen import RecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.svgLib.path import parse_path
from fontTools.ttLib import TTFont
from shapely import LineString, Polygon, unary_union
from shapely.geometry.polygon import orient

STUDY = Path(__file__).resolve().parent
FONT = STUDY.parents[1] / "quickshell/.config/quickshell/assets/pixelart-icons.ttf"
DEVICES = dict(re.findall(
    r"(\w+):\s*'(<path[^']+)'",
    (STUDY / "icons.js").read_text().split("const devices = {")[1].split("};")[0],
))
DEVICES.update({
    "wifi_off": '<path d="M2 7h3V5h4V3h6v2h4v2h3M5 12h3v-2h3V8h2v2h3v2h3M9 16h2v-2h2v2h2M2 3l20 18"/>',
    "bell_off": '<path d="M10 4h4v2h3v8h2v3H5v-3h2V6h3zm0 16h4M3 3l18 18"/>',
    "pulse": '<path d="M8 3h8v2h3v3h2v8h-2v3h-3v2H8v-2H5v-3H3V8h2V5h3zM6 12h3l2-4 2 8 2-4h3"/>',
    "bluetooth": '<path d="M11 3l6 5-11 8m5-13v18l6-5L6 8"/>',
    "journal": '<path d="M6 3h14v17H6V3zm-3 4h5m-5 5h5m-5 5h5m4-10h4m-4 4h4"/>',
    "apps": '<path d="M3 3h7v7H3zm11 0h7v7h-7zM3 14h7v7H3zm11 0h7v7h-7z"/>',
})
ROLES = (
    "wifi", "wifi_off", "ethernet", "audio", "muted", "update", "clock",
    "bell", "bell_off", "battery", "compass", "memory", "storage", "pulse",
    "bluetooth", "journal", "apps", "folder",
)


def outline(markup):
    shapes = []
    for path, attributes in re.findall(r'<path d="([^"]+)"([^>]*)', markup):
        pen = RecordingPen()
        parse_path(path, pen)
        points = []
        for command, args in pen.value:
            if command == "moveTo":
                points = [args[0]]
            elif command == "lineTo":
                points.append(args[0])
            elif command in ("closePath", "endPath"):
                if 'stroke="none"' in attributes:
                    shapes.append(Polygon(points))
                else:
                    if command == "closePath" and points[0] != points[-1]:
                        points.append(points[0])
                    shapes.append(LineString(points).buffer(1, cap_style="square", join_style="mitre"))
            else:
                raise ValueError(f"Unexpected SVG path command {command}")
    return unary_union(shapes)


def main():
    font = TTFont(FONT, recalcTimestamp=False)
    units = font["head"].unitsPerEm
    middle = (font["hhea"].ascent + font["hhea"].descent) / 2

    for codepoint, role in enumerate(ROLES, start=0xf020):
        name = "quest." + role
        shape = outline(DEVICES[role])
        pen = TTGlyphPen(None)
        for polygon in getattr(shape, "geoms", [shape]):
            polygon = orient(polygon)
            for ring in (polygon.exterior, *polygon.interiors):
                points = [(round(x * units / 24), round(middle + (12 - y) * units / 24))
                          for x, y in list(ring.coords)[:-1]]
                pen.moveTo(points[0])
                for point in points[1:]:
                    pen.lineTo(point)
                pen.closePath()
        glyph = pen.glyph()
        glyph.recalcBounds(font["glyf"])
        font["glyf"][name] = glyph
        font["hmtx"][name] = (units, glyph.xMin)
        for cmap in font["cmap"].tables:
            if cmap.isUnicode():
                cmap.cmap[codepoint] = name
    font.save(FONT)


if __name__ == "__main__":
    main()
