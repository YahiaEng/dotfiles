"""Atlas cursor geometry in a shared 32-unit coordinate system."""

INK = "#171b22"
LIGHT = "#fff8eb"
STYLES = ("Facet", "Comet", "Pixel", "Nib", "Halo", "Windows", "MacOS", "Home-Computer")
SIZES = (24, 28, 32, 40, 48, 64)
LOOPS = ("wait", "progress")
TRANSITIONS = ("pointer", "grabbing", "copy", "move", "not-allowed")
ALIASES = {
    "default": "left_ptr arrow top_left_arrow",
    "pointer": "hand2 hand1 pointing_hand 9d800788f1b08800ae810202380a0822 e29285e634086352946a0e7090d73106",
    "wait": "watch",
    "progress": "left_ptr_watch half-busy 00000000000000020006000e7e9ffc3f 08e8e1c95fe2fc01f976f1e063a24ccd 3ecb610c1bf2410f44200f48c40d3599",
    "grab": "openhand open_hand",
    "grabbing": "closedhand closed_hand dnd-none",
    "copy": "dnd-copy 1081e37283d90000800003c07f3ef6bf 6407b0e94181790501fd1e167b474872 b66166c04f8c3109214a4fbd64a50fc8",
    "move": "dnd-move fleur all-scroll all-resize size_all 4498f0e0c1937ffe01fd06f973665830 9081237383d90e509aa00f00170e968f",
    "not-allowed": "no-drop dnd-no-drop dnd_no_drop forbidden crossed_circle 03b6e0fcb3499374a867c041f52298f0",
    "text": "xterm ibeam",
    "vertical-text": "vertical_text",
    "crosshair": "cross cross_reverse tcross cell",
    "ew-resize": "sb_h_double_arrow col-resize size_hor h_double_arrow",
    "ns-resize": "sb_v_double_arrow row-resize size_ver v_double_arrow",
    "nwse-resize": "bd_double_arrow size_fdiag",
    "nesw-resize": "fd_double_arrow size_bdiag",
    "n-resize": "top_side", "s-resize": "bottom_side",
    "w-resize": "left_side", "e-resize": "right_side",
    "nw-resize": "top_left_corner", "ne-resize": "top_right_corner",
    "sw-resize": "bottom_left_corner", "se-resize": "bottom_right_corner",
    "alias": "dnd-link link", "help": "question_arrow dnd-ask", "context-menu": "",
    "zoom-in": "", "zoom-out": "",
}

def hotspot(name):
    if name == "pointer":
        return (12, 4)
    if name in ("grab", "grabbing"):
        return (16, 17)
    if name in ("default", "progress", "copy", "move", "not-allowed",
                "help", "alias", "context-menu"):
        return (4, 3)
    return (16, 16)

def frame_count(name):
    return 3 if name in LOOPS else 5 if name in TRANSITIONS else 1

def outline(path, fill):
    return "".join(f'<path d="{path}" fill="{fill}" stroke="{color}" stroke-width="{width}" stroke-linejoin="round" stroke-linecap="round"/>' for color, width in [(INK, 3.8), (LIGHT, 1.35)])

def arrow(accent, style):
    if style == "windows":
        return outline("M4 3 L24 18 H15 L20 27 L16 29 L11 20 L5 25 Z", LIGHT) + f'<path d="M7 9 L17 17 H8 Z" fill="{accent}"/>'
    if style == "macos":
        return ('<path d="M4 3V26L10 20L14 29L18 27L14 18H23Z" '
                'fill="#101012" stroke="#ffffff" stroke-width="1.65" stroke-linejoin="round"/>')
    if style == "home-computer":
        return outline("M4 3 H9 L26 20 H17 L21 26 L17 30 L11 22 L5 27 Z", accent) + (
            f'<path d="M5 5 H9 L24 20 H16 M6 6 V24 L11 19" fill="none" stroke="{LIGHT}" stroke-width="1.5"/>'
            f'<path d="M11 20 L17 28 L20 26" fill="none" stroke="{INK}" stroke-width="1.5"/>'
        )
    if style == "nib":
        body = outline("M4 3 L19 6 L25 15 L16 24 L8 18 Z", accent)
        return body + f'<path d="M4 3 L15 15" stroke="{INK}" stroke-width="1.5"/><circle cx="15" cy="15" r="2.4" fill="{INK}"/>'
    if style == "halo":
        return outline("M4 3 L17 8 A9 9 0 1 1 9 18 Z", INK) + f'<circle cx="17" cy="17" r="5.8" fill="none" stroke="{accent}" stroke-width="3"/>'

    if style == "comet":
        sail = "M4 3 Q14 12 28 13 Q17 16 12 28 Q11 16 4 3 Z"
        return outline(sail, accent) + '<path d="M7 7 Q14 14 22 14 Q16 15 13 19 Z" fill="'+INK+'"/>'
    if style == "pixel":
        return outline("M4 3h4v4h4v4h4v4h4v4h4v3h-9v6h-4v-7H8v3H4Z", INK) + f'<path d="M7 9h3v4h4v4h4v2H7Z" fill="{accent}"/>'

    return outline("M4 3 L25 18 L16 19 L20 27 L16 29 L12 20 L6 26 Z", INK) + f'<path d="M6 6 L21 17 L13 17 Z" fill="{accent}"/>'

def rotor(accent, frame, style):
    if style == "halo":
        segment = "M16 4 A4 4 0 1 1 15.99 4 Z"
    elif style == "nib":
        segment = "M16 3 L20 10 L16 13 L12 10 Z"
    elif style == "comet":
        segment = "M6 11 Q10 1 20 5 Q11 5 9 14 Q7 17 5 15 Q4 14 6 11 Z"
    elif style == "pixel":
        segment = "M11 4h9v6h-9Z"
    elif style == "home-computer":
        segment = "M11 4 H21 L23 6 L21 12 H11 L9 6 Z"
    elif style == "windows":
        segment = "M14 4 H18 V10 H14 Z"
    elif style == "macos":
        colors = ("#ff4357", "#ff9327", "#ffdc38", "#38cf75", "#1cbced", "#4877fa", "#9852ee", "#f349b0")
        blades = "".join(f'<path transform="rotate({i * 45} 16 16)" fill="{color}" '
                         'd="M16 16Q10 10 16 4A12 12 0 0 1 24.5 7.5Q16 9 16 16"/>'
                         for i, color in enumerate(colors))
        return (f'<g transform="rotate({frame * 120} 16 16)">{blades}</g>'
                '<circle cx="16" cy="16" r="12" fill="none" stroke="#ffffff" stroke-width="1"/>')
    else:
        segment = "M15 4 L21 8 L16 12 L11 9 Z"
    return "".join(f'<g transform="rotate({i*120} 16 16)">' + outline(segment, accent if i == frame else INK) + "</g>" for i in range(3))

def hand(name, accent, frame, style):
    if name == "pointer":
        body = "M12 4 Q14 3 15 6 L15 13 Q17 10 19 13 Q21 11 23 14 Q26 12 27 16 L26 23 L22 28 L13 28 L6 18 Q4 14 8 15 L12 18 Z"
    else:
        fold = frame / 4 if name == "grabbing" else 0
        y = 4 + 9 * fold
        body = f"M10 17 L8 {y+3} Q8 {y} 11 {y+2} L14 14 L12 {y} Q13 {y-2} 15 {y} L18 14 L17 {y+1} Q19 {y-1} 20 {y+1} L22 15 L22 {y+5} Q24 {y+2} 25 {y+5} L27 19 Q27 24 22 28 L13 28 Q9 25 5 17 Q4 13 7 14 Z"
    highlight = LIGHT if name == "pointer" and frame in (1, 2) else accent
    if style == "halo":
        return outline(body, INK) + f'<circle cx="18" cy="21" r="4" fill="none" stroke="{highlight}" stroke-width="2.5"/>'
    if style == "nib":
        return outline(body, INK) + f'<path d="M12 16 L23 19 L22 24 L17 26 Z" fill="{highlight}"/><path d="M13 17 L19 22" stroke="{INK}"/>'
    if style == "home-computer":
        curl = frame * 2 if name == "grabbing" else 0
        if name == "pointer":
            body = "M12 4 H16 V14 H23 L26 17 V24 L22 28 H13 L6 20 V15 H9 L12 18 Z"
        else:
            body = f"M5 15 H9 L11 18 V{5+curl} H15 V{4+curl} H19 V{8+curl} H23 V{13+curl} H26 V23 L22 28 H12 L5 21 Z"
        return outline(body, INK) + f'<path d="M11 20 L15 16 H23 V21 L19 25 H14 Z" fill="{highlight}"/>'
    if style == "pixel":
        curl = frame * 2 if name == "grabbing" else 0
        if name == "pointer":
            body = "M12 4h4v10h4v-2h4v3h3v9h-3v4H13v-3h-3v-4H7v-6h3v3h2Z"
        else:
            body = f"M6 15h3v3h2V{5+curl}h3v8h2V{4+curl}h3v10h2V{7+curl}h3v9h3v8h-3v4H13v-3H9v-4H6Z"
        return outline(body, INK) + f'<path d="M13 19h10v3h-3v3h-7Z" fill="{highlight}"/>'
    if style == "comet":
        return outline(body, accent) + f'<path d="M10 18 Q17 24 25 16 Q22 28 15 25 Z" fill="{LIGHT if highlight == LIGHT else INK}"/>'
    if style == "windows":
        return outline(body, LIGHT) + f'<path d="M12 20 H23 V23 H12 Z" fill="{highlight}"/>'
    if style == "macos":
        return f'<path d="{body}" fill="#ffffff" stroke="#161619" stroke-linejoin="round" stroke-width="1.65"/>'
    return outline(body, INK) + f'<path d="M11 18 L24 16 L20 25 L15 25 Z" fill="{highlight}"/>'

def svg(name, frame, accent, style="facet"):
    if name in ("pointer", "grab", "grabbing"):
        body = hand(name, accent, frame, style)
    elif name == "wait":
        body = rotor(accent, frame, style)
    elif name == "progress":
        body = arrow(accent, style) + '<g transform="translate(15 15) scale(.52)">' + rotor(accent, frame, style) + "</g>"
    elif name in ("copy", "move", "not-allowed", "help", "alias", "context-menu"):
        glyph = {"copy":"M23 19v8 M19 23h8", "move":"M18 23h9l-4 -4 M27 23l-4 4",
                 "not-allowed":"M20 20l6 6", "help":"M21 21q2 -5 5 -1q1 2 -3 4 M23 26v1",
                 "alias":"M20 26l6 -6h-5 M26 20v5", "context-menu":"M20 21h6 M20 25h6"}[name]
        offset = (frame-4)*.65 if name in TRANSITIONS else 0
        badge = {"facet": "M23 16 A7 7 0 1 1 22.99 16 Z",
                 "comet": "M23 15 L31 23 L23 30 L15 23 Z",
                 "nib": "M15 20 L19 16 H27 L30 19 V26 L26 30 H19 L15 26 Z",
                 "halo": "M23 15 A8 8 0 1 1 22.99 15 Z",
                 "windows": "M16 16 H30 V30 H16 Z",
                 "macos": "M20 16 H26 Q30 16 30 20 V26 Q30 30 26 30 H20 Q16 30 16 26 V20 Q16 16 20 16 Z",
                 "home-computer": "M17 17 H27 L30 20 V27 L27 30 H17 L15 28 V20 Z",
                 "pixel": "M18 17 H28 V19 H30 V27 H28 V29 H18 V27 H16 V19 H18Z"}[style]
        body = arrow(accent, style) + f'<g transform="translate({offset} 0)">' + outline(badge, INK) + f'<path d="{glyph}" fill="none" stroke="{accent}" stroke-width="2.2" stroke-linecap="round"/></g>'
    elif name in ("text", "vertical-text"):
        beam = {"facet": "M11 5 L16 7 L21 5 M16 7 V25 M11 27 L16 25 L21 27",
                "comet": "M11 4 Q16 10 21 4 M16 7 V25 M11 28 Q16 22 21 28",
                "nib": "M10 6 L16 8 L22 4 M16 8 V24 M10 28 L16 24 L22 26",
                "halo": "M12 5 Q16 9 20 5 M16 7 V25 M12 27 Q16 23 20 27",
                "windows": "M11 5 H21 M16 5 V27 M11 27 H21",
                "macos": "M11 6 Q16 10 21 6 M16 8 V24 M11 26 Q16 22 21 26",
                "home-computer": "M10 6 H22 M13 9 H19 M16 9 V23 M13 23 H19 M10 26 H22",
                "pixel": "M10 5 H22 M16 5 V27 M10 27 H22"}[style]
        body = outline(beam, "none")
        if name == "vertical-text":
            body = '<g transform="rotate(90 16 16)">' + body + "</g>"
    elif name == "crosshair":
        body = outline("M16 4v8 M16 20v8 M4 16h8 M20 16h8", "none")
    elif name.endswith("-resize"):
        angle = {"ew":0,"e":0,"w":180,"ns":90,"s":90,"n":270,"nwse":45,"se":45,"nw":225,"nesw":-45,"ne":-45,"sw":135}[name.split("-")[0]]
        left = "L10 23 L3 16 L10 9 L10 14" if name in ("ew-resize","ns-resize","nwse-resize","nesw-resize") else "L6 18 L6 14"
        arrowhead = {"pixel": "M22 9 H25 V12 H27 V14 H29 V18 H27 V20 H25 V23 H22",
                     "windows": "M22 10 L29 16 L22 22",
                     "macos": "M22 10 Q26 12 29 16 Q26 20 22 22",
                     "home-computer": "M21 9 H24 L29 14 V18 L24 23 H21",
                     "nib": "M22 8 L29 13 V19 L22 24"}.get(style, "M22 9 L29 16 L22 23")
        body = f'<g transform="rotate({angle} 16 16)">' + outline(f"{arrowhead} L22 18 {left} L22 14 Z", accent) + "</g>"
    elif name.startswith("zoom-"):
        body = outline("M20 20 L27 27 M22 14 A8 8 0 1 1 6 14 A8 8 0 1 1 22 14 Z", INK)
        body += f'<path d="M10 14h8 {"M14 10v8" if name=="zoom-in" else ""}" stroke="{accent}" stroke-width="2"/>'
    else:
        body = arrow(accent, style)
    if style in ("pixel", "windows", "home-computer"):
        body = body.replace('stroke-linejoin="round"', 'stroke-linejoin="miter" stroke-miterlimit="2"').replace('stroke-linecap="round"', 'stroke-linecap="square"')
    elif style == "comet" and (name.endswith("-resize") or name == "crosshair"):
        body += f'<circle cx="16" cy="16" r="2.4" fill="{INK}" stroke="{LIGHT}" stroke-width="1"/>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32">{body}</svg>'
