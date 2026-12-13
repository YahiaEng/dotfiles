#!/usr/bin/env python3
"""Render the Luciole icon packs and check legibility without color cues."""

from collections import Counter
import configparser
from io import BytesIO
from itertools import combinations
import json
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
from unittest.mock import patch
from xml.etree import ElementTree as ET

from PIL import Image, ImageChops


REPO = Path(__file__).resolve().parents[1]
ENGINE = REPO / "theme-engine/.config/theme-engine"
SIZES = {16: 5, 24: 12, 32: 20}
PLATFORM_MINIMUM = {16: 12, 24: 35, 32: 60}
MODES = {
    "light": ("#fbfaf6", "#262d39"),
    "dark": ("#242436", "#eeeae4"),
}
NS = "{http://www.w3.org/2000/svg}"


def raster(svg, size):
    png = subprocess.check_output(["rsvg-convert", "-w", str(size), "-h", str(size)], input=svg)
    with Image.open(BytesIO(png)) as image:
        return image.convert("RGBA")


def grayscale(image, surface):
    tile = Image.new("RGBA", image.size, surface)
    tile.alpha_composite(image)
    return tile.convert("L")


def different_pixels(first, second):
    """Count pixels whose grayscale levels differ by at least 24 of 255."""
    return sum(ImageChops.difference(first, second).histogram()[24:])


def check_symbol(data, named_glyph, path, blank_scroll):
    svg = ET.fromstring(data)
    mark = next((element for element in svg if element.get("data-layer") == "symbol"), None)
    if named_glyph != (mark is not None):
        raise ValueError(f"Wrong symbol layer for {path}")
    full = raster(data, 64)
    box = full.getchannel("A").getbbox()
    if box is None or min(*box[:2], 64 - box[2], 64 - box[3]) < 1:
        raise ValueError(f"Clipped silhouette for {path}")
    if mark is None:
        return
    isolated = ET.Element(NS + "svg", {"viewBox": "0 0 64 64"})
    isolated.append(mark)
    mask = raster(ET.tostring(isolated), 64).getchannel("A")
    left, top, right, bottom = mask.getbbox()
    if not (18 <= left < right <= 46 and 20 <= top < bottom <= 52):
        raise ValueError(f"Symbol falls outside the central area for {path}")
    svg.remove(mark)
    body = raster(ET.tostring(svg), 64)
    body_alpha = body.getchannel("A")
    surface = MODES["light"][0]
    difference = ImageChops.difference(grayscale(full, surface), grayscale(body, surface))
    pixels = [(x, y) for y in range(top, bottom) for x in range(left, right)
              if mask.getpixel((x, y)) >= 200]
    if any(body_alpha.getpixel(point) < 248 for point in pixels):
        raise ValueError(f"Symbol extends past its background in {path}")
    if sum(difference.getpixel(point) >= 52 for point in pixels) < .84 * len(pixels):
        raise ValueError(f"Symbol lacks contrast in {path}")
    if blank_scroll is not None:
        changed = ImageChops.difference(full, blank_scroll).convert("RGB").getbbox()
        if not changed or min(changed[0], changed[1], 64 - changed[2], 64 - changed[3]) < 17:
            raise ValueError(f"Symbol or tint touches a scroll roller or corner in {path}")


def check_pack(folder, icons, surface):
    index = configparser.ConfigParser()
    index.read(folder / "index.theme")
    sections = index["Icon Theme"]["Directories"].split(",")
    expected_sections = {f"scalable/{context}" for context, *_ in icons}
    if set(sections) != expected_sections or any(index[section]["Type"] != "Scalable" for section in sections):
        raise ValueError(f"Incomplete icon index: {folder.name}")
    canonical = {}
    filenames = []
    for context, _, glyph, names in icons:
        first, *aliases = names.split()
        directory = folder / "scalable" / context
        path = directory / f"{first}.svg"
        canonical[first] = path, bool(glyph)
        svg = path.read_bytes()
        for alias in aliases:
            if (directory / f"{alias}.svg").read_bytes() != svg:
                raise ValueError(f"{folder.name} alias {alias} diverged from {first}")
        filenames.extend((first, *aliases))
    if (len(canonical), len(filenames)) != (38, 95):
        raise ValueError(f"Incorrect icon or lookup name count in {folder.name}")
    duplicates = [name for name, count in Counter(filenames).items() if count > 1]
    if duplicates:
        raise ValueError(f"Conflicting lookup names in {folder.name}: {duplicates}")

    scroll = None
    if folder.name == "Atlas-Files-pixel-quest":
        scroll = raster(canonical["application-x-generic"][0].read_bytes(), 64)
    data = {}
    for name, (path, glyph) in canonical.items():
        data[name] = path.read_bytes()
        check_symbol(data[name], glyph, path, scroll if path.parent.name == "mimetypes" else None)

    sizes = {}
    for size, minimum in SIZES.items():
        images = {name: grayscale(raster(svg, size), surface) for name, svg in data.items()}
        blank = Image.new("RGB", (size, size), surface).convert("L")
        for name, image in images.items():
            outline = ImageChops.difference(image, blank).histogram()
            # Include antialiased outlines on pale papers at compact sizes.
            if sum(outline[16:]) < size:
                raise ValueError(f"Barely visible {size}px icon: {canonical[name][0]}")
        closest = min((different_pixels(a, b), first, second)
                      for (first, a), (second, b) in combinations(images.items(), 2))
        changed, first, second = closest
        if changed < minimum:
            raise ValueError(f"{folder.name} {size}px {first}/{second}: only {changed} distinct pixels")
        sizes[size] = images
        print(f"{folder.name:28} {size:2}px  nearest pair {first}/{second}: {changed}")
    return len(canonical), len(filenames), sizes


def main():
    sys.dont_write_bytecode = True
    sys.path.insert(0, str(ENGINE / "lib"))
    import luciole_theme

    expected_styles = {path.stem for path in (ENGINE / "desktops").glob("*.json")}
    if luciole_theme.STYLES.keys() != expected_styles:
        raise ValueError("Desktop catalog and file icon themes differ")
    packs = len(expected_styles)
    with TemporaryDirectory(prefix="atlas-icon-check-") as directory:
        output = Path(directory)
        for mode, (surface, ink) in MODES.items():
            # The palette drives Luciole chrome. Icon materials are tested in grayscale.
            palette = dict.fromkeys(luciole_theme.COLOR_ROLES.values(), "#96a8bf")
            palette.update(surface=surface, onSurface=ink, onSurfaceVariant=ink)
            (output / "palette.json").write_text(json.dumps(palette))
            (output / "mode").write_text(mode)
            with patch.dict(os.environ, {"XDG_DATA_HOME": str(output / "published")}):
                luciole_theme.render(output)
            print(f"{mode} background")
            platform_art = {}
            for style in luciole_theme.STYLES:
                roles, names, images = check_pack(output / "file-icons" / f"Atlas-Files-{style}",
                                                  luciole_theme.ICONS, surface)
                if style in ("windows", "macos"):
                    platform_art[style] = images
            for size, minimum in PLATFORM_MINIMUM.items():
                for name, windows in platform_art["windows"][size].items():
                    macos = platform_art["macos"][size][name]
                    if different_pixels(windows, macos) < minimum:
                        raise ValueError(f"Windows and macOS {name} are too similar at {size}px in {mode} mode")
    pairs = roles * (roles - 1) // 2 * packs * len(SIZES) * len(MODES)
    print(f"{packs} packs, {roles} distinct designs and {names} names per pack, {pairs} comparisons passed")
    print(f"{roles * len(SIZES) * len(MODES)} Windows and macOS comparisons passed")


if __name__ == "__main__":
    main()
