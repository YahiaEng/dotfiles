"""Draw the six approved Luciole icon packs, including Ink mode for Paper."""

import luciole_platform_icons


# Marks are drawn on a 20-unit canvas. Filled shapes and cutouts hold up in
# Luciole's compact list and column views.
MARKS = {
    "home": "M0 9 10 0l10 9-3 1v10h-5v-6H8v6H3V10z",
    "download": "M8 0h4v9h5l-7 7-7-7h5zM1 15h3v2h12v-2h3v5H1z",
    "text": "M1 1h17v3H1zM1 8h14v3H1zM1 15h9v3H1z",
    "image": "M0 1h20v17H0zM3 4v11l5-6 4 4 2-2 3 3V4zm9 3a2 2 0 1 1 4 0 2 2 0 0 1-4 0z",
    "audio": "M7 4 18 1v14a4 3 0 1 1-3-3V6L10 8v10a4 3 0 1 1-3-3z",
    "video": "M3 0 19 10 3 20z",
    "desktop": "M0 1h20v13h-8v3h5v3H3v-3h5v-3H0zm3 3v7h14V4z",
    "share": "M6 8l7-4 2 2-8 5 8 4-2 3-7-5a4 4 0 1 1 0-5zm11-8a4 4 0 1 1 0 8 4 4 0 0 1 0-8zm0 12a4 4 0 1 1 0 8 4 4 0 0 1 0-8z",
    "remote": "M0 1h8v8H0zm12 10h8v8h-8zM9 4h7v6h-3V7H9zM4 10h3v3h4v3H4z",
    "template": "M0 0h15v4h5v16H5v-4H0zm3 3v10h2V4h7V3zm5 4v10h9V7z",
    "projects": "M6 1h8v5h6v13H0V6h6zm2 2v3h4V3zM3 10v3h14v-3h-5l-1 2H9l-1-2z",
    "star": "M10 0l3 6 7 1-5 5 1 7-6-3-6 3 1-7-5-5 7-1z",
    "zip": "M5 0h5v3H5zm5 3h5v3h-5zM5 6h5v3H5zm5 3h5v3h-5zm-3 4h7l2 5-2 2H7l-2-2zm2 3v2h3v-2z",
    "pdf": "M4 1h9l5 3v6l-5 3H8v6H4zm4 4v4h5l1-1V6l-1-1z",
    "code": "m2 10 5-6 2 2-4 4 4 4-2 2zm16 0-5-6-2 2 4 4-4 4 2 2zm-7-9h3l-5 18H6z",
    "markdown": "M0 3h3l4 5 4-5h3v14h-3V9l-4 4-4-4v8H0zm17 2h3v8h2l-3.5 5-3.5-5h2z",
    "data": "M0 3h7v6H0zm12 0h8v2h-8zm0 4h6v2h-6zM0 12h7v6H0zm12 0h8v2h-8zm0 4h6v2h-6z",
    "terminal": "M0 2h20v4H0zm3 7 2-2 6 6-6 6-2-2 4-4zm9 7h7v3h-7z",
    "table": "M0 1h20v18H0zm3 6v3h6V7zm8 0v3h6V7zm-8 6v3h6v-3zm8 0v3h6v-3z",
    "presentation": "M0 1h20v3H0zm2 5h16v10h-6v4H8v-4H2zm3 8h10l-2-5-3 3-2-2z",
    "type": "M8 0h4l8 19h-5l-2-5H6l-2 5H0zm2 5-3 6h5z",
}

PIXEL_MARKS = {
    "home": ("...#...", "..###..", ".#####.", "#######", ".#####.", ".##.##.", ".##.##."),
    "download": ("..###..", "..###..", "..###..", "#######", ".#####.", "...#...", "#######"),
    "text": ("#######", ".......", "#####..", ".......", "######.", ".......", "###...."),
    "image": ("#######", "#...#.#", "#.....#", "#..#..#", "#.###.#", "#######", "#######"),
    "audio": ("..#####", "..#...#", "..#...#", "..#...#", "###.###", "###.###", "##..##."),
    "video": (".#.....", ".###...", ".#####.", ".######", ".#####.", ".###...", ".#....."),
    "desktop": ("#######", "#.....#", "#.....#", "#.....#", "#######", "...#...", ".#####."),
    "share": (".....##", "....###", "..##...", "##.....", "###....", "...####", ".....##"),
    "remote": ("###....", "###.##.", "###..#.", ".......", ".#..###", ".##.###", "....###"),
    "template": ("#####..", "#...#..", "#.#####", "#.#...#", "###...#", "..#...#", "..#####"),
    "projects": ("..###..", "..#.#..", "#######", "#######", "#..#..#", "#######", "#######"),
    "star": ("...#...", "...#...", "#######", ".#####.", "..###..", ".##.##.", ".#...#."),
    "zip": ("..##...", "...##..", "..##...", "...##..", "..###..", "..#.#..", "..###.."),
    "pdf": (".####..", ".##.##.", ".##.##.", ".####..", ".##....", ".##....", ".##...."),
    "code": (".......", "..#.##.", ".#...#.", "##...##", ".#.##..", "..##...", "......."),
    "markdown": (".......", "##.##.#", "#####.#", "#.#.#.#", "#...###", "#...#.#", "......."),
    "data": ("##.....", "##.####", ".......", ".......", "##.....", "##.####", "......."),
    "terminal": ("#######", ".......", ".#.....", "..#....", ".#.....", "....###", "......."),
    "table": ("#######", "#######", "#..#..#", "#######", "#..#..#", "#..#..#", "#######"),
    "presentation": ("#######", ".......", ".#...#.", ".#.#.#.", ".#####.", "...#...", "..###.."),
    "type": ("..###..", ".##.##.", ".#...#.", ".#####.", "##...##", "##...##", "##...##"),
}


PIXEL_TRASH = '<path fill="$ink" d="M6 8h12V5h12v3h12v9h-4v20h-4v5H14v-5h-4V17H6z"/><path fill="$base" d="M13 17h22v19h-4v3H17v-3h-4z"/><path fill="$light" d="M9 10h30v5H9zM15 20h3v14h-3zm15 0h3v14h-3z"/>'


PIXEL_FULL_TRASH = ('<path fill="$ink" d="M9 5h9v3h6v3h3V5h9v3h6v12h-4v17h-4v6H14v-6h-4V20H6V8h3z"/>'
                    '<path fill="$light" d="M9 8h9v3h6v6H9zm21 0h6v3h3v6H27v-6h3z"/>'
                    '<path fill="$base" d="M9 20h30v3h-4v14h-4v3H17v-3h-4V23H9z"/>'
                    '<path fill="$ink" d="M17 25h3v10h-3zm11 0h3v10h-3z"/>')


PIXEL_DEVICES = {
    "drive": '<path fill="$ink" d="M3 17h6v-6h30v6h6v21h-6v3H9v-3H3z"/>'
             '<path fill="$light" d="M9 17h6v-3h18v3h6v6H9z"/><path fill="$base" d="M6 23h36v12H6z"/>'
             '<path fill="$ink" d="M9 28h15v4H9zm24 0h6v4h-6z"/>',
    "usb": '<path fill="$ink" d="M15 3h18v12h6v24h-3v6H12v-6H9V15h6z"/>'
           '<path fill="$light" d="M18 6h12v9H18z"/><path fill="$deep" d="M18 7h3v4h-3zm9 0h3v4h-3z"/>'
           '<path fill="$base" d="M12 18h24v21H12z"/><path fill="$light" d="M18 25h12v6H18z"/>',
    "network": '<path fill="$ink" d="M9 3h30v3h3v36h-3v3H9v-3H6V6h3z"/>'
               '<path fill="$base" d="M9 9h30v30H9z"/><path fill="$deep" d="M9 17h30v4H9zm0 11h30v4H9z"/>'
               '<path fill="$light" d="M13 11h15v3H13zm0 12h15v3H13zm0 11h15v3H13zm18-23h5v3h-5zm0 12h5v3h-5zm0 11h5v3h-5z"/>',
    "workgroup": '<path fill="$ink" d="M15 3h18v15h-6v6h15v6h5v15H27V30h9v-3H12v3h9v15H1V30h5v-6h15v-6h-6z"/>'
                 '<path fill="$base" d="M18 6h12v9H18zm12 27h15v9H30zM3 33h15v9H3z"/>'
                 '<path fill="$light" d="M18 6h12v3H18zm12 27h15v3H30zM3 33h15v3H3z"/>',
    "computer": '<path fill="$ink" d="M3 6h42v30H30v3h9v6H9v-6h9v-3H3z"/>'
                '<path fill="$base" d="M6 9h36v24H6zm15 27h6v6h-6z"/>'
                '<path fill="$deep" d="M9 12h30v15H9z"/><path fill="$light" d="M12 15h12v3H12zm0 6h6v3h-6zm21 8h6v3h-6z"/>',
    "optical": '<path fill="$ink" d="M15 3h18v3h6v6h6v24h-6v6h-6v3H15v-3H9v-6H3V12h6V6h6z'
               'M21 18h6v3h3v6h-3v3h-6v-3h-3v-6h3z" fill-rule="evenodd"/>'
               '<path fill="$base" d="M15 6h18v3h6v6h3v18h-3v6h-6v3H15v-3H9v-6H6V15h3V9h6z'
               'M18 15h12v3h3v12h-3v3H18v-3h-3V18h3z" fill-rule="evenodd"/>'
               '<path fill="$light" d="M12 12h9v3h-6v6h-3zm24 15v9h-9v-3h6v-6z"/>',
}


# Base material, highlight, midtone, outline, accent, and details.
MATERIALS = {
    "atlas": ("#271e55", "#c2d7ff", "#645ff2", "#282653", "#62ffe0", "#f4f8ff"),
    "pixel-quest": ("#43244b", "#fff0a8", "#ef9b4d", "#301a32", "#7ce0a2", "#fff5c7"),
    "home-computer": ("#373c38", "#f5e9c6", "#c1b78f", "#252d28", "#95f58b", "#193b36"),
    "windows": ("#c87517", "#fff1ab", "#f7b947", "#9a5a19", "#187ddc", "#fff9ed"),
    "macos": ("#1757ae", "#b9f4ff", "#54acfa", "#185483", "#0878c7", "#f2fcff"),
    "paper": ("#6c4830", "#fff4cd", "#e9c58e", "#413329", "#a64135", "#faedce"),
    "ink": ("#363037", "#d8c4aa", "#554447", "#e8dbbd", "#ffc48c", "#352c36"),
}


ACCENTS = {
    "home": "#77d5c1", "download": "#65d0ff", "text": "#c8bcff", "image": "#85dc96", "audio": "#f69bcc",
    "video": "#fbb179", "desktop": "#78b9ff", "share": "#54cdd1", "remote": "#a6afff",
    "template": "#e7c688", "code": "#84c5ff", "projects": "#f1b58e", "star": "#fbd46a",
    "markdown": "#99d6fc", "zip": "#edb781", "pdf": "#f59a8c", "data": "#9dd9b9",
    "terminal": "#8fdbb5", "table": "#86d9ab", "presentation": "#f5ae79", "type": "#aeb1f8",
}


def vector(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">{body}</svg>'


def gradients(style, accent):
    base, light, mid, edge, _, _ = MATERIALS[style]
    platform_gradient = {
        "windows": ('<linearGradient id="winBlue" x2=".25" y2="1"><stop stop-color="#5bc1ee"/>'
                    '<stop offset="1" stop-color="#125484"/></linearGradient>'),
        "macos": ('<linearGradient id="macBlue" x2="0" y2="1"><stop stop-color="#91e0ff"/>'
                  '<stop offset=".38" stop-color="#56c1ff"/><stop offset="1" stop-color="#238bf2"/></linearGradient>'),
    }.get(style, "")
    return (
        f'<defs><linearGradient id="case" x2=".28" y2="1"><stop stop-color="{light}"/>'
        f'<stop offset=".46" stop-color="{mid}"/><stop offset="1" stop-color="{base}"/></linearGradient>'
        f'<linearGradient id="face" x2=".1" y2="1"><stop stop-color="{light}"/>'
        f'<stop offset=".27" stop-color="{light}"/><stop offset="1" stop-color="{mid}"/></linearGradient>'
        f'<linearGradient id="panel" x2=".5" y2="1"><stop stop-color="{accent}"/>'
        f'<stop offset="1" stop-color="{mid}"/></linearGradient>'
        f'{platform_gradient}'
        '<linearGradient id="metal" x2=".2" y2="1"><stop stop-color="#fafaff"/>'
        '<stop offset=".55" stop-color="#d1dce7"/><stop offset="1" stop-color="#879bb6"/></linearGradient>'
        '<linearGradient id="sheet" x2=".35" y2="1"><stop stop-color="#ffffff"/>'
        '<stop offset="1" stop-color="#e4edf8"/></linearGradient></defs>'
    )


def pixel_mark(key, center_x, center_y, cell):
    lit = [(x, y) for y, row in enumerate(PIXEL_MARKS[key]) for x, bit in enumerate(row) if bit == "#"]
    left, top = (min(point[axis] for point in lit) for axis in (0, 1))
    right, bottom = (max(point[axis] for point in lit) + 1 for axis in (0, 1))
    x = center_x - (left + right) * cell / 2
    y = center_y - (top + bottom) * cell / 2
    pixels = "".join(f"M{a} {b}h1v1h-1z" for a, b in lit)
    return f'<path data-layer="symbol" fill="#35263e" d="{pixels}" transform="translate({x:g} {y:g}) scale({cell:g})"/>'


def glyph(style, key, context, accent):
    if not key:
        return ""
    is_folder = context == "places"
    if style == "pixel-quest":
        if is_folder:
            panel = (f'<path fill="{accent}" d="M23 29h18v3h4v18h-4v3H23v-3h-4V32h4z"/>'
                     '<path fill="#fff2ca" opacity=".58" d="M23 29h18v2H23z"/>')
            return panel + pixel_mark(key, 32, 41, 2.8)
        panel = f'<path fill="{accent}" d="M17 17h30v30H17z" opacity=".82"/>'
        return panel + pixel_mark(key, 32, 32, 3.4)

    backdrop = ""
    center = 38 if is_folder else 35
    scale = 1
    if style == "atlas":
        center = 37 if is_folder else 35
        paint = accent
        scale = 1.08
    elif style == "home-computer":
        center = 38 if is_folder else 40
        scale = .87
        if is_folder:
            backdrop = '<rect x="18" y="27" width="28" height="22" rx="2" fill="#f3eed6" stroke="#8c8d72"/>'
            paint = "#304538"
        else:
            backdrop = '<rect x="19" y="29" width="26" height="23" rx="1.5" fill="#24362d"/>'
            paint = "#b0ef9c"
    else:
        paint = MATERIALS[style][3]
        if key in ("pdf", "star", "download"):
            paint = MATERIALS[style][4]
        center = 37 if is_folder else 36
        scale = .98
    x = 32 - 10 * scale
    y = center - 10 * scale
    return (backdrop + f'<path data-layer="symbol" fill="{paint}" d="{MARKS[key]}"'
            f' fill-rule="evenodd" transform="translate({x:g} {y:g}) scale({scale:g})"/>')


def folder(style, open_folder):
    base, light, mid, edge, glow, text = MATERIALS[style]
    if style == "pixel-quest":
        top = ('<path fill="#3e2337" d="M11 4h42v4h5v15h-5v6H11v-6H6V8h5z"/>'
               '<path fill="#de8d46" d="M11 8h42v4h2v9h-2v5H11v-5H9v-9h2z"/>'
               '<path fill="#65324c" d="M13 16h38v13H13z"/>'
               '<path fill="#ffe28b" d="M19 20h6v9h-6zm13-6h5v12h-5zm11 7h6v7h-6z"/>'
               '<path fill="#43223a" d="M9 24h6v9H9zm40 0h6v9h-6z"/>') if open_folder else (
               '<path fill="#43223a" d="M9 14h8V9h30v5h8v6h4v22H5V20h4z"/>'
               '<path fill="#ffcc6b" d="M13 17h7v-5h24v5h7v4h4v11H9V21h4z"/>'
               '<path fill="#ffe69b" d="M20 12h24v4H20zM10 23h44v4H10z"/>')
        return (top + '<path fill="#43223a" d="M5 30h54v22h-5v5H10v-5H5z"/>'
                '<path fill="#c57648" d="M9 32h46v18h-5v4H14v-4H9z"/>'
                '<path fill="#f6bb6a" d="M9 32h46v4H9zM13 39h4v12h-4zm35 0h4v12h-4z"/>'
                '<path fill="#662d45" d="M27 33h10v12H27z"/><path fill="#ffdf84" d="M29 32h6v10h-6z"/>')
    if style == "atlas":
        back = ('<path fill="#211b47" d="M5 18l9-9h16l6 6h17l6 6v29l-8 7H11l-6-6z"/>'
                '<path fill="#887add" d="M7 18l8-7h14l6 6h17l5 5H7z"/>')
        if open_folder:
            return (back + '<path fill="#312755" d="M8 23h48v23H8z"/>'
                    '<path fill="#daf2ff" d="M15 15h28l6 6v17H15z"/>'
                    '<path stroke="#635db2" stroke-width="2" d="M19 21h17m-17 5h23"/>'
                    '<path fill="#473b87" d="M9 32l48-4-5 22-6 5H11l-5-5z"/>'
                    '<path fill="#8a83ed" d="M9 32l48-4-1 3-48 4z"/>'
                    '<path fill="#67e6cc" d="M38 52h11l-3 3H29z"/>')
        return (back + '<path fill="#473b87" d="M7 25l7-4h38l5 4v24l-7 6H12l-5-5z"/>'
                '<path fill="#bcadfa" d="M14 21h38l5 4H7z"/>'
                '<path fill="#7163c0" d="M7 25h3v24l4 6h-2l-5-5z"/>'
                '<path fill="#67e6cc" d="M38 52h15l-3 3H29z"/>')
    if style == "home-computer":
        lid = ('<path fill="#27312b" d="M5 19h7l6-8h14l5 5h18q4 0 4 4v34H5z"/>'
               '<path fill="#beb897" d="M8 21h6l6-7h11l5 5h19v32H8z"/>')
        if open_folder:
            return (lid + '<path fill="#41534a" d="M10 23h43v20H10z"/>'
                    '<path fill="#e4e6bb" d="M18 14h28l4 6v19H16V17z"/>'
                    '<path d="M21 21h16m-16 5h19" stroke="#526554" stroke-width="2"/>'
                    '<path fill="#29362c" d="M6 33h54l-7 22H10z"/>'
                    '<path fill="#d6cda8" d="M9 35h48l-6 17H12z"/>'
                    '<path fill="#f3edcc" d="M9 35h48l-1 3H10z"/>')
        return (lid + '<path fill="#e3dbb6" d="M8 22h48v28l-2 2H10l-2-2z"/>'
                '<path fill="#f7f0d3" d="M9 22h46v2H11v24H9z"/>'
                '<path fill="#a39c7c" d="M10 49h44l-1 2H11z"/>')
    surface = base if style == "ink" else light
    outline = f'stroke="{edge}" stroke-width="2" stroke-linejoin="round"'
    stock = f'<path fill="{mid}" {outline} d="M5 16h18l7 6h28v31H5z"/>'
    if open_folder:
        return (stock + f'<path fill="{text}" {outline} d="M13 10h34l5 24H9z"/>'
                f'<path d="M17 16h18m-19 5h24m-25 5h18" fill="none" stroke="{edge}" stroke-width="1.6"/>'
                f'<path fill="{surface}" {outline} d="M9 32l50-3-5 17-9 9H5z"/>'
                f'<path fill="{mid}" {outline} d="M45 55v-9h9z"/>')
    return (stock + f'<path fill="{surface}" {outline} d="M5 25h53v19l-10 9H5z"/>'
            f'<path fill="{mid}" {outline} d="M48 53v-9h10z"/>'
            f'<path stroke="{edge}" stroke-width="1" opacity=".52" d="M11 48h8m-8-2h5"/>')


def document(style, accent):
    base, light, mid, edge, glow, text = MATERIALS[style]
    if style == "pixel-quest":
        return ('<path fill="#43243b" d="M16 7h32v2h8v9h-6v28h6v9h-8v2H16v-2H8v-9h6V18H8V9h8z"/>'
                '<path fill="#ffedb7" d="M15 14h34v36H15z"/>'
                '<path fill="#dba56a" d="M15 14h2v36h-2zm32 0h2v36h-2z"/>'
                '<path fill="#e7a760" d="M10 10h44v6H10zm0 38h44v5H10z"/>'
                '<path fill="#ffdc93" d="M12 10h40v2H12zm0 38h40v2H12z"/>'
                '<path fill="#b77953" d="M10 15h44v2H10zm0 37h44v2H10z"/>')
    if style == "home-computer":
        return ('<path fill="#2d362b" d="M10 5h40l5 7v47H10z"/>'
                '<path fill="#aba989" d="M13 8h35l4 5v42H13z"/>'
                '<path fill="#e1dabb" d="M13 8h35v3H16v41h-3z"/><path fill="#3f5749" d="M21 8h24v15H21z"/>'
                '<path fill="#c2c8b1" d="M33 9h8v12h-8z"/><path fill="#efe7c9" d="M17 28h32v25H17z"/>'
                '<path fill="#486356" d="M19 31h3v18h-3zm24 0h3v18h-3z"/>')
    if style == "atlas":
        return ('<path fill="#211b47" d="M15 9l6-5h20l13 15v32l-9 9H15l-6-6V16z"/>'
                '<path fill="#473b87" d="M16 10l5-4h18l13 14v30l-8 8H16l-5-5V16z"/>'
                f'<path fill="{accent}" d="M39 6v14h13zM28 55h20l-4 3H23z"/>'
                '<path fill="#9c8be0" d="M16 10l5-4h16v2H22l-5 4-4 5v29h-2V16z"/>')
    return (f'<path fill="{base}" opacity=".42" d="M14 9h26l15 13v35H14z"/>'
            f'<path fill="{text if style == "ink" else light}" stroke="{edge}" stroke-width="2" '
            'stroke-linejoin="round" d="M10 5h28l14 14v38H10z"/>'
            f'<path fill="{mid}" stroke="{edge}" stroke-width="1.5" d="M38 5v14h14z"/>'
            f'<path stroke="{edge}" opacity=".51" d="M14 13h18m-18 4h12m18 8 4 4m-4 1 4 4M16 54h16"/>'
            f'<path fill="{glow}" d="M11 7h7v5h-7z"/>')


def hardware(style, shape):
    base, light, mid, edge, glow, _ = MATERIALS[style]
    if style == "pixel-quest":
        pixel = PIXEL_DEVICES[shape]
        for key, tone in {"ink": edge, "base": "#8370c7", "deep": "#4a3969", "light": "#b8f9b4"}.items():
            pixel = pixel.replace("$" + key, tone)
        return f'<g transform="translate(2 2) scale(1.25)" shape-rendering="crispEdges">{pixel}</g>'
    inner = mid
    signal = glow
    contours = {
        "drive": ('M6 25 16 13h32l10 12v23l-6 6H12l-6-6z',
                  f'<path fill="{light}" d="M9 25l9-10h28l8 10z"/><rect x="11" y="31" width="42" height="17" rx="3" fill="{base}"/>'
                  f'<path fill="{signal}" d="M16 38h17v3H16zm27-2h5v5h-5z"/>'),
        "usb": ('M24 5h16v18h9v30l-6 6H21l-6-6V23h9z',
                '<path fill="url(#metal)" d="M26 7h12v15H26z"/><path fill="#445767" d="M28 10h2v6h-2zm6 0h2v6h-2z"/>'
                f'<rect x="21" y="30" width="22" height="19" rx="3" fill="{base}"/><path fill="{signal}" d="M26 37h12v5H26z"/>'),
        "network": ('M17 6h30l6 6v42l-6 5H17l-6-5V12z',
                    f'<path fill="{base}" d="M17 14h30v9H17zm0 12h30v9H17zm0 12h30v9H17z"/>'
                    f'<path fill="{signal}" d="M21 17h16v3H21zm0 12h13v3H21zm0 12h16v3H21zm20-24h3v3h-3zm0 12h3v3h-3zm0 12h3v3h-3z"/>'),
        "workgroup": ('M21 6h22v16h-8v9h19v9h6v17H37V40h11v-4H16v4h11v17H4V40h6v-9h19v-9h-8z',
                      f'<path fill="{signal}" d="M25 10h14v8H25zM8 44h15v9H8zm33 0h15v9H41z"/>'),
        "computer": ('M9 7h46l5 6v29l-6 5H38v6h11v5H15v-5h11v-6H10l-6-5V14z',
                     f'<rect x="10" y="14" width="45" height="25" rx="5" fill="{base}"/>'
                     f'<path fill="{signal}" d="M16 21h5v3h-5zm5 6h11v3H21zm25 15h6v3h-6z"/>'),
        "optical": ('M32 4a28 28 0 1 1 0 56 28 28 0 0 1 0-56zm0 20a8 8 0 1 0 0 16 8 8 0 0 0 0-16z',
                    f'<path fill="{light}" d="M13 17l9-7 6 10-8 5zm28 21 10 5-8 10-7-8z"/>'
                    f'<path d="M13 35a19 19 0 0 1 17-21m21 15a19 19 0 0 1-17 21" fill="none" stroke="{signal}" stroke-width="2"/>'),
    }
    d, detail = contours[shape]
    if style == "home-computer" and shape == "computer":
        d = "M5 7h54v39h-7v11H12V46H5z"
    if style in ("paper", "ink") and shape == "drive":
        detail += f'<path d="M24 16l4 5m1-5 4 5m1-5 4 5" fill="none" stroke="{edge}" stroke-width="1.1" opacity=".56"/>'
    return f'<path d="{d}" fill="{inner}" fill-rule="evenodd" stroke="{edge}" stroke-width="2" stroke-linejoin="round"/>' + detail


def trash(style, full):
    base, light, mid, edge, glow, _ = MATERIALS[style]
    if style == "pixel-quest":
        shape = PIXEL_FULL_TRASH if full else PIXEL_TRASH
        for key, color in {"ink": edge, "light": "#ffe0a7", "deep": base, "base": "#e29b73"}.items():
            shape = shape.replace("$" + key, color)
        return f'<g transform="translate(0 0) scale(1.3333)" shape-rendering="crispEdges">{shape}</g>'
    top = (f'<path fill="{light}" stroke="{edge}" stroke-width="1.6" d="M15 23 9 12l13-7 9 13 9-13 13 8-4 12z"/>'
           f'<path stroke="{edge}" opacity=".65" d="m16 13 5 8m23-8-4 8"/>') if full else (
           f'<path fill="{light}" stroke="{edge}" stroke-width="1.7" d="M9 23v-3l4-6h11v-6h16v6h11l4 6v3z"/>')
    fill = mid
    return (top + f'<path fill="{fill}" stroke="{edge}" stroke-width="2" stroke-linejoin="round" '
            'd="M11 24h42l-5 28-7 6H23l-7-6z"/>'
            f'<path d="M22 30l3 20m7-20v20m10-20-3 20" fill="none" stroke="{edge}" opacity=".65" stroke-width="3"/>'
            f'<path fill="{glow if full else light}" d="M13 23h38l-1 4H14z"/>')


def render_icon(style, context, shape, mark, dark):
    if style == "paper" and dark:
        style = "ink"
    accent = ACCENTS.get(mark, MATERIALS[style][4])

    if style in ("windows", "macos"):
        body = luciole_platform_icons.artwork(style, context, shape, mark, MARKS.get(mark, ""))
    elif shape.startswith("trash"):
        body = trash(style, shape == "trash-full")
    elif context == "devices":
        body = hardware(style, shape)
    else:
        body = folder(style, shape == "folder-open") if context == "places" else document(style, accent)
        body += glyph(style, mark, context, accent)
    return vector(gradients(style, accent) + body)
