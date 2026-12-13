"""Original Explorer- and Finder-inspired icon artwork."""

WINDOWS_PLACES = {
    "home": ("#49abdf", "#095b98"),
    "download": ("#59d2b0", "#04736f"),
    "text": ("#97caff", "#276bbb"),
    "image": ("#75b7e9", "#265b99"),
    "audio": ("#ff9fa3", "#b82758"),
    "video": ("#b898f7", "#6442b0"),
    "desktop": ("#77d9f5", "#1576b3"),
    "share": ("#71d5c1", "#057d72"),
    "remote": ("#aaaff3", "#4447a7"),
    "template": ("#82cbdc", "#176893"),
    "code": ("#bdb8f4", "#5a4bad"),
    "projects": ("#ffd185", "#b86822"),
    "star": ("#ffe29a", "#a3630e"),
}

FILE_TONES = {
    "text": ("#a4cdff", "#164b88"), "markdown": ("#a5dce5", "#125867"),
    "image": ("#98ddf4", "#12496d"), "audio": ("#ffd1df", "#8c204c"),
    "video": ("#e2cbff", "#5b3294"), "zip": ("#ffe0a4", "#74440e"),
    "pdf": ("#ffc4bd", "#8b2333"), "code": ("#cfdaff", "#363c86"),
    "data": ("#b9e4d0", "#16526a"), "terminal": ("#a5e0cf", "#154c46"),
    "table": ("#b1e2ba", "#245c37"), "presentation": ("#ffd4a8", "#763819"),
    "desktop": ("#a8d5fb", "#154d84"), "type": ("#dacdff", "#543a83"),
}

WINDOWS_FOLDERS = {
    "closed": (
        '<path fill="#b57719" d="M5 18q0-6 6-6h17l6 6h20q5 0 5 5v27q0 4-5 4H10q-5 0-5-4z"/>'
        '<path fill="#e5a134" d="M6 18q0-5 5-5h16l6 6h21q4 0 4 4v10H6z"/>'
        '<path fill="url(#face)" d="M6 26q0-5 6-5h42q4 0 4 4v24q0 4-4 4H11q-5 0-5-4z"/>'
        '<path fill="#fff5b8" d="M12 22h41q3 0 4 2H9q1-2 3-2z"/>'),
    "open": (
        '<path fill="#b36c22" d="M6 19q0-6 6-6h15l7 5h19q5 0 5 5v22H6z"/>'
        '<path fill="#de9228" d="M8 20q0-5 5-5h13l6 5h21q3 0 3 4v12H8z"/>'
        '<path fill="#fff3cf" stroke="#b88439" stroke-width="1.2" d="M12 16h24l6 5v18H12z"/>'
        '<path fill="#fafcff" stroke="#acc2d8" stroke-width="1.2" d="M23 21l22-9 7 6v22H24z"/>'
        '<path fill="none" stroke="#7e9bb3" stroke-width="2" d="m29 25 14-5m-13 9 13-5"/>'
        '<path fill="url(#face)" stroke="#b77821" stroke-width="1.1" d="M10 31h44q5 0 4 5l-7 14q-2 4-6 4H12q-5 0-5-5v-13q0-5 3-5z"/>'
        '<path fill="#fff5b8" d="M11 32h43l-1 2H8z"/>'),
}


def mark(path, color, center_x, center_y, scale):
    return (f'<path data-layer="symbol" fill="{color}" fill-rule="evenodd" d="{path}" '
            f'transform="translate({center_x - 10 * scale:g} {center_y - 10 * scale:g}) scale({scale:g})"/>')


def windows_folder(shape, kind, path):
    if shape == "folder-open":
        return WINDOWS_FOLDERS["open"]
    if not kind:
        return WINDOWS_FOLDERS["closed"]

    light, dark = WINDOWS_PLACES[kind]
    # A colored object rises above a shallow amber pocket. Its silhouette
    # distinguishes the Explorer places before the embossed symbol is read.
    shapes = {
        "home": "M12 29 30 9q2-2 4 0l18 20v17H12z",
        "download": "M14 16h36v28l-7 8H21l-7-8z",
        "text": "M14 13h28l8 8v29H14z",
        "image": "M11 15h39q4 0 4 4v29H11z",
        "audio": "M17 13h31q5 0 5 5v29H11V20z",
        "video": "M10 17h44v31H10z",
        "desktop": "M9 15h46v30H38v5H26v-5H9z",
        "remote": "M14 14h36v34H14z",
        "template": "M11 16h33l9 8v25H11z",
        "projects": "M13 17h9v-6h20v6h9v32H13z",
    }
    outline = shapes.get(kind, "M14 16h36v31l-5 5H19l-5-5z")
    trim = ""
    if kind == "image":
        trim = '<path fill="#fff7bc" d="M45 21h4v4h-4z"/>'
    elif kind == "video":
        trim = ('<path fill="#c8b7f3" d="M13 19h38v5H13zM13 43h38v4H13z"/>'
                '<path fill="#553684" d="M16 20h5v3h-5zm13 0h5v3h-5zm13 0h5v3h-5z"/>')
    elif kind == "text":
        trim = '<path fill="#e9f4ff" d="M42 13v8h8z"/>'
    elif kind == "desktop":
        trim = '<path fill="#e5f8ff" d="M12 18h40v3H12z"/>'
    return (
        '<path fill="#f0af3f" stroke="#a3621d" stroke-width="1.1" d="M6 29q0-5 5-5h13l6 5h23q5 0 5 5v14q0 5-5 5H11q-5 0-5-5z"/>'
        f'<path fill="{light}" stroke="{dark}" stroke-width="1.6" stroke-linejoin="round" d="{outline}"/>' + trim +
        '<path fill="url(#face)" d="M7 46q0-2 4-2h42q4 0 4 2v3q0 3-4 3H11q-4 0-4-3z"/>'
        '<path fill="#fff1b2" d="M11 45h42v1.5H11z"/>' + mark(path, "#123649", 32, 33, 1.04)
    )


def mac_folder(shape, kind, path):
    # A wide cyan face, short recessed tab and a bottom bevel. The artwork is
    # hand-drawn here. Finder's folder symbolism is the visual reference.
    back = (
        '<path fill="#238bc9" stroke="#1c76b4" stroke-width="1" '
        'd="M4 21q0-5 6-5h11q4 0 7 4l2 2h24q6 0 6 5v20q0 4-5 4H9q-5 0-5-5z"/>'
        '<path fill="#8cddf5" d="M9 16h12q4 0 7 5H7q1-4 2-5z"/>'
    )
    if shape == "folder-open":
        return (back + '<path fill="#216f9c" d="M7 25h49v19H7z"/>'
                '<path fill="url(#sheet)" stroke="#7ba3b4" d="M10 22h24l6 6v14H10z"/>'
                '<path fill="#cde7ee" stroke="#8babbb" d="M23 18h27v22H23z"/>'
                '<path d="M29 24h14m-14 4h16" stroke="#5e81a3" stroke-width="1.6"/>'
                '<path fill="url(#macBlue)" stroke="#218fc4" stroke-width="1.1" '
                'd="M8 32h49q3 0 2 3l-6 12q-2 5-8 5H12q-6 0-7-6L4 36q0-4 4-4z"/>'
                '<path d="M10 33.5h44" fill="none" stroke="#bcf0ff" stroke-width="1.6" stroke-linecap="round"/>')
    front = ('<path fill="url(#macBlue)" d="M8 24h47q5 0 5 5v16q0 6-6 6H9q-5 0-5-5V30q0-6 4-6z"/>'
             '<path fill="#82dafa" d="M9 24h45q3 0 4 2H6q1-2 3-2z"/>'
             '<path fill="#217dbb" d="M7 48h50q-1 3-5 3H11q-3 0-4-3z"/>')
    return back + front + (mark(path, "#104664", 32, 37.4, .94) if kind else "")


def windows_file(kind, path):
    card = (
        '<path fill="#748ca6" opacity=".52" d="M15 9h28l9 12v35q0 4-4 4H15q-5 0-5-5V14q0-5 5-5z"/>'
        '<path fill="url(#sheet)" stroke="#829db7" stroke-width="1.15" '
        'd="M13 5h25l13 13v35q0 5-5 5H13q-4 0-4-4V10q0-5 4-5z"/>'
        '<path fill="#b9ccdf" d="M38 6v9q0 3 3 3h9z"/>'
        '<path fill="#fff" d="M13 7h24v1.5H14q-2 0-2 2v40h-1.5V10q0-3 2.5-3z"/>'
    )
    if not kind:
        return card
    light, dark = FILE_TONES[kind]
    return (card + '<path fill="#a3b6c9" d="M16 18h15v2H16zm0 5h21v2H16z"/>'
            f'<rect x="12" y="28" width="33" height="24" rx="4" fill="{dark}"/>'
            f'<path fill="{light}" d="M16 29h25l2 2H14z" opacity=".75"/>'
            '<path fill="#fff" d="M46 35h3v14h-3z" opacity=".75"/>'
            + mark(path, "#fff", 29, 40, .98))


def mac_file(kind, path):
    sheet = (
        '<path fill="#6f7d8c" opacity=".38" d="M17 8h23l12 13v35q0 4-5 4H17q-4 0-4-4V13q0-5 4-5z"/>'
        '<path fill="#fcfdfd" stroke="#acb8bf" stroke-width="1.1" d="M16 5h23l11 11v40q0 3-3 3H16q-4 0-4-4V9q0-4 4-4z"/>'
        '<path fill="#dbe5ea" d="M39 6v8q0 3 3 3h7z"/>'
        '<path fill="#f0f4f7" d="M13 51h36v5q0 2-2 2H17q-4 0-4-3z"/>'
        '<path stroke="#d1dae3" d="M15 51.5h32"/>'
    )
    if not kind:
        return sheet
    light, dark = FILE_TONES[kind]
    pane = ('<rect x="18" y="21" width="28" height="27" rx="2.5" fill="#eef3f7" stroke="#d0dbe4"/>'
            f'<path fill="{light}" d="M20 43h24v3H20z"/>')
    # A thumbnail on the paper rather than the large Windows association tile.
    return sheet + pane + mark(path, dark, 32, 33.7, .94)


WIN_DEVICES = {
    "drive": (
        '<path fill="#6987a3" d="M6 28 15 15h34l9 13v18q0 5-5 5H11q-5 0-5-5z"/>'
        '<path fill="url(#metal)" d="M7 28l9-12h32l9 12z"/>'
        '<rect x="8" y="29" width="48" height="20" rx="3" fill="#264254"/>'
        '<path fill="#668da6" d="M13 34h30v3H13z"/>'
        '<path fill="#70e2ae" d="M41 41h4v4h-4zm7 0h4v4h-4z"/>'),
    "usb": (
        '<path fill="#688ca5" stroke="#2d5174" stroke-width="1.4" d="M23 6h18v18h7v29q0 5-5 5H21q-5 0-5-5V24h7z"/>'
        '<path fill="url(#metal)" d="M24 7h16v17H24z"/><path fill="#426276" d="M27 11h3v6h-3zm7 0h3v6h-3z"/>'
        '<rect x="17" y="25" width="30" height="31" rx="4" fill="url(#winBlue)"/>'
        '<path fill="#c4f1ff" d="M23 31h18v3H23zm5 13h8v4h-8z"/>'),
    "network": (
        '<path fill="#344d69" d="M12 7h37q4 0 4 4v44q0 4-4 4H12q-4 0-4-4V11q0-4 4-4z"/>'
        '<path fill="#718daa" d="M9 12h43v4H9z"/>'
        '<path fill="#172b42" d="M13 19h35v9H13zm0 12h35v9H13zm0 12h35v9H13z"/>'
        '<path fill="#93c9ec" d="M17 22h18v2H17zm0 12h18v2H17zm0 12h18v2H17z"/>'
        '<path fill="#65d4b5" d="M41 21h4v4h-4zm0 12h4v4h-4zm0 12h4v4h-4z"/>'),
    "workgroup": (
        '<path fill="#40657f" d="M18 8h28v20H35v8h16v5h8v15H36V41h9v-2H19v2h9v15H5V41h8v-5h16v-8H18z"/>'
        '<path fill="#91d2f6" d="M20 10h24v14H20zM7 43h19v10H7zm31 0h19v10H38z"/>'
        '<path fill="#2675aa" d="M22 12h20v4H22zm-13 33h15v2H9zm31 0h15v2H40z"/>'),
    "computer": (
        '<path fill="#2d4b69" d="M8 8h48q4 0 4 4v33q0 4-4 4H36v5h10v4H18v-4h10v-5H8q-4 0-4-4V12q0-4 4-4z"/>'
        '<rect x="7" y="11" width="50" height="32" rx="2" fill="url(#winBlue)"/>'
        '<path fill="#83d4f5" opacity=".7" d="M9 12h45v3H9zm5 24q10-12 19-12t21 5v11H14z"/>'
        '<path fill="#bfd8e4" d="M24 45h16v2H24z"/>'),
    "optical": (
        '<path fill="#9a8ddb" stroke="#625797" stroke-width="1.2" fill-rule="evenodd" '
        'd="M32 5a27 27 0 1 1 0 54 27 27 0 0 1 0-54zm0 20a7 7 0 1 0 0 14 7 7 0 0 0 0-14z"/>'
        '<path fill="#ebdbff" d="m14 14 11-6 4 13-9 6zm22 29 8-6 10 9-12 10z"/>'
        '<path fill="none" stroke="#4e69af" stroke-width="2.2" d="M15 30a17 17 0 0 1 15-16m19 19a17 17 0 0 1-15 16"/>'),
}

MAC_DEVICES = {
    "drive": (
        '<path fill="url(#metal)" stroke="#8697a1" stroke-width="1" d="M7 27 12 20h40l5 7v15q0 4-4 4H11q-4 0-4-4z"/>'
        '<path fill="#fafcff" d="M12 21h40l4 6H8z"/>'
        '<path stroke="#a6b9c0" d="M8 30h48"/><path fill="#778e99" d="M43 35h8v2h-8z"/>'
        '<circle cx="49" cy="41" r="1.8" fill="#539d75"/>'),
    "usb": (
        '<path fill="#6c889c" d="M25 6h14v15h5v31q0 6-6 6H26q-6 0-6-6V21h5z"/>'
        '<path fill="url(#metal)" d="M26 7h12v14H26z"/><path fill="#527083" d="M28 11h2v5h-2zm6 0h2v5h-2z"/>'
        '<rect x="22" y="22" width="20" height="34" rx="8" fill="url(#metal)"/>'
        '<path fill="#66869a" d="M27 38h10v3H27z"/>'),
    "network": (
        '<path fill="url(#metal)" stroke="#728b9b" d="M15 16q0-8 8-8h18q8 0 8 8v33q0 7-7 7H22q-7 0-7-7z"/>'
        '<path fill="#f7fcff" d="M22 10h20q4 0 5 5H17q2-5 5-5z"/>'
        '<path stroke="#678292" stroke-width="2.7" stroke-linecap="round" d="M21 25h21m-21 9h21m-21 9h21"/>'
        '<circle cx="38" cy="50" r="2" fill="#488e74"/>'),
    "workgroup": (
        '<path fill="#798fa1" d="M20 8h24v16H35v10h17v8h6v14H38V42h9v-3H17v3h9v14H6V42h6v-8h17V24h-9z"/>'
        '<rect x="21" y="9" width="22" height="13" rx="2" fill="url(#macBlue)"/>'
        '<rect x="7" y="43" width="18" height="11" rx="2" fill="url(#macBlue)"/>'
        '<rect x="39" y="43" width="18" height="11" rx="2" fill="url(#macBlue)"/>'
        '<path fill="#dbf6fe" d="M24 12h16v2H24zM10 46h12v2H10zm32 0h12v2H42z"/>'),
    "computer": (
        '<path fill="#8598a3" d="M10 7h44q5 0 5 5v30q0 5-5 5H38l2 7h7v4H17v-4h7l2-7H10q-5 0-5-5V12q0-5 5-5z"/>'
        '<rect x="6" y="8" width="52" height="38" rx="4" fill="url(#metal)"/>'
        '<rect x="8" y="10" width="48" height="28" rx="2" fill="#163348"/>'
        '<path fill="#58b8df" d="M10 13h44v22H10z"/>'
        '<path fill="#a4e4ef" d="M10 14h44v6q-10-4-22 4T10 29z"/>'
        '<path fill="#d5e3e9" d="M27 48h10l2 7H25z"/>'),
    "optical": (
        '<path fill="url(#metal)" stroke="#98a9b7" stroke-width="1.1" fill-rule="evenodd" '
        'd="M32 5a27 27 0 1 1 0 54 27 27 0 0 1 0-54zm0 19a8 8 0 1 0 0 16 8 8 0 0 0 0-16z"/>'
        '<path fill="#f3d6b7" d="m13 16 9-7 5 9-8 6z"/><path fill="#b5e6d7" d="m42 41 10 4-6 8-10-6z"/>'
        '<path fill="none" stroke="#96afc7" stroke-width="1.7" d="M21 31a11 11 0 1 1 10 12m-18-3a20 20 0 0 0 32 8"/>'),
}


def trash(style, full):
    if style == "windows":
        top = ('<path fill="#fff5d2" stroke="#90a0aa" stroke-width="1.2" d="M15 22 12 11l13-4 5 9 8-7 13 5-4 9z"/>'
               if full else '<path fill="#c7dbeb" stroke="#7d9bac" d="M12 21l4-6h32l4 6v4H12z"/>')
        return (top + '<path fill="#dceaf3" stroke="#6b8da6" stroke-width="1.4" stroke-linejoin="round" '
                'd="M13 22h38l-5 30q-1 5-5 5H23q-5 0-5-5z"/>'
                '<path fill="#f9fdff" d="M16 24h32l-1 3H17z"/>'
                '<path fill="#2677a7" d="M23 37l6-7h5l3 4-4 2-2-3-5 6zm16-1 5 7-2 4H31v-4h8l-3-5zm-15 5 3 2 1 5h-6l-2-4z"/>')
    top = ('<path fill="#edf5f7" stroke="#a3b1b8" d="M17 25 14 14l11-5 5 8 7-6 11 5-2 9z"/>'
           if full else '<ellipse cx="32" cy="22" rx="17" ry="5" fill="#8fa6b6" stroke="#667f8a"/>')
    return (top + '<path fill="url(#metal)" stroke="#8098a6" stroke-width="1.4" stroke-linejoin="round" '
            'd="M15 23q17 6 34 0l-5 28q-1 5-12 5t-12-5z"/>'
            '<path fill="#eaf5f7" d="M18 26q14 5 28 0l-1 4q-12 4-26 0z"/>'
            '<path d="m21 32 4 17m3-16 2 18m5-18-1 18m7-19-3 17m-16-11q10 3 20 0m-19 6q9 2 18 0" '
            'fill="none" stroke="#597386" stroke-width="1.4" opacity=".74"/>')


def artwork(style, context, shape, kind, path):
    if shape.startswith("trash"):
        return trash(style, shape == "trash-full")
    if context == "devices":
        return (WIN_DEVICES if style == "windows" else MAC_DEVICES)[shape]
    if context == "places":
        if style == "windows":
            return windows_folder(shape, kind, path)
        return mac_folder(shape, kind, path)
    if style == "windows":
        return windows_file(kind, path)
    return mac_file(kind, path)
