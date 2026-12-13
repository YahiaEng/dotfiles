"""Compile a complete cursor family before publishing its immutable directory."""
import hashlib
import io
import json
import os
from pathlib import Path
import struct
import tempfile
import zipfile

import cairo
import gi
gi.require_version("Rsvg", "2.0")
from gi.repository import Rsvg
from artwork import ALIASES, LOOPS, TRANSITIONS, frame_count, hotspot, svg

def words(*values):
    return struct.pack("<" + "I" * len(values), *values)

def raster(source, size):
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    view = Rsvg.Rectangle()
    view.width = view.height = size
    Rsvg.Handle.new_from_data(source.encode()).render_document(cairo.Context(surface), view)
    return surface

def write_xcursor(path, frames):
    offset = 16 + len(frames) * 12
    with path.open("wb") as stream:
        stream.write(b"Xcur" + words(16, 0x10000, len(frames)))
        for size, chunk in frames:
            stream.write(words(0xfffd0002, size, offset))
            offset += len(chunk)
        for _, chunk in frames:
            stream.write(chunk)

def chunk(size, surface, hx, hy, delay):
    w, h = surface.get_width(), surface.get_height()
    return size, words(36, 0xfffd0002, size, 1, w, h, hx, hy, delay) + bytes(surface.get_data())

def compile_bundle(root, theme, prefs, accent):
    for folder in ("cursors", "hyprcursors", "preview"):
        (root / folder).mkdir()
    (root / "manifest.hl").write_text(f"name = {theme}\ndescription = Atlas {prefs['style'].title()} cursor\nversion = 1\ncursors_directory = hyprcursors\n")
    (root / "index.theme").write_text(f"[Icon Theme]\nName={theme}\nInherits=Adwaita\n")
    size = prefs["size"]
    scales = sorted({size, round(size*1.25), round(size*1.5), size*2, size*3})
    for name, aliases in ALIASES.items():
        hx, hy = hotspot(name)
        sources = [svg(name, i, accent, prefs["style"]) for i in range(frame_count(name))]
        for i, source in enumerate(sources):
            (root / "preview" / f"{name}-{i}.svg").write_text(source)
        sequence = list(range(len(sources)))
        settled = sequence[-1] if name in TRANSITIONS else 0
        standard = sequence if prefs["animate"] and name in LOOPS else [settled]
        variants = [(name, standard, aliases.split())]
        if prefs["animate"] and name in TRANSITIONS:
            variants.append(("atlas-enter-" + name, sequence, ["atlas-enter-" + a for a in aliases.split()]))
        for key, frames, overrides in variants:
            xframes = []
            meta = [f"hotspot_x = {hx/32}", f"hotspot_y = {hy/32}", "resize_algorithm = bilinear"]
            with zipfile.ZipFile(root / "hyprcursors" / (key + ".hlc"), "w", zipfile.ZIP_DEFLATED) as archive:
                for pixels in scales:
                    for i in frames:
                        surface = raster(sources[i], pixels)
                        delay = 300 if name in LOOPS else 30
                        filename = f"{pixels}-{i}.png"
                        data = io.BytesIO()
                        surface.write_to_png(data)
                        archive.writestr(filename, data.getvalue())
                        meta.append(f"define_size = {pixels}, {filename}, {delay}")
                        xframes.append(chunk(pixels, surface, int(hx*pixels/32+.5), int(hy*pixels/32+.5), delay))
                meta.extend("define_override = " + alias for alias in overrides)
                archive.writestr("meta.hl", "\n".join(meta) + "\n")
            write_xcursor(root / "cursors" / key, xframes)
            for alias in overrides:
                (root / "cursors" / alias).symlink_to(key)
        if prefs["tilt"] and name in ("default", "pointer"):
            # The private pose bank is indexed by the compositor. Transparent
            # padding leaves room for a full lean either side of the hotspot.
            bank = []
            for pixels in scales:
                x = int(hx*pixels/32+.5)
                y = int(hy*pixels/32+.5)
                for angle in range(-60, 61, 6):
                    for i in ([0, 1] if name == "pointer" and prefs["animate"] else [settled]):
                        surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, pixels*2, pixels*2)
                        cr = cairo.Context(surface)
                        px, py = pixels, pixels//2
                        cr.translate(px, py)
                        cr.rotate(angle * 3.141592653589793 / 180)
                        cr.set_source_surface(raster(sources[i], pixels), -x, -y)
                        cr.paint()
                        bank.append(chunk(pixels, surface, px, py, 0))
            write_xcursor(root / "cursors" / ("atlas-lean-"+name), bank)

def publish(prefs, accent):
    icons = Path(os.environ.get("XDG_DATA_HOME", Path.home()/".local/share")) / "icons"
    icons.mkdir(parents=True, exist_ok=True)
    digest = hashlib.sha256()
    for file in ("render.py", "artwork.py"):
        digest.update(Path(__file__).with_name(file).read_bytes())
    digest.update(json.dumps([prefs, accent], sort_keys=True).encode())
    motion = "tilt" if prefs["tilt"] else "steady"
    name = f"Atlas-Facet-{motion}-{digest.hexdigest()[:16]}"
    dest = icons/name
    if not dest.is_dir():
        with tempfile.TemporaryDirectory(dir=icons) as staging:
            built = Path(staging)/name
            built.mkdir()
            compile_bundle(built, name, prefs, accent)
            try:
                built.rename(dest)
            except OSError:
                if not dest.is_dir():
                    raise
    # Hyprcursor 0.1 also searches this fixed per-user directory when
    # XDG_DATA_HOME is customized.
    conventional = Path.home()/".local/share/icons"
    if conventional.resolve() != icons.resolve():
        conventional.mkdir(parents=True, exist_ok=True)
        alias = conventional/name
        try:
            alias.symlink_to(dest, target_is_directory=True)
        except FileExistsError:
            if alias.resolve() != dest.resolve():
                raise
    return name
