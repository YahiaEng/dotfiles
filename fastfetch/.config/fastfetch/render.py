#!/usr/bin/env python3
"""Lay out the themed Fastfetch output using the terminal's current dimensions."""

import os
import re
import sys
import unicodedata


TEXT_LOGOS = ("arch", "star", "cyberpunk_mask", "illuminati")
SGR = re.compile(r"\x1b\[[0-9;:]*m")
SGR_PARTS = re.compile(r"(\x1b\[[0-9;:]*m)")
RULE = re.compile(r"([┌├└])─+([┐┤┘])")
TOP_RULE = re.compile(r"(?:\x1b\[[0-9;:]*m)*┌─+┐")
RESET = "\x1b[0m"


def terminal_size():
    import fcntl
    import struct
    import termios

    try:
        with open("/dev/tty", "rb") as tty:
            rows, columns, _, _ = struct.unpack(
                "HHHH", fcntl.ioctl(tty, termios.TIOCGWINSZ, bytes(8))
            )
    except OSError:
        return 80, 24
    return columns or 80, rows or 24


def cell_width(char):
    if unicodedata.category(char) in ("Mn", "Me", "Cc", "Cf"):
        return 0
    return 2 if unicodedata.east_asian_width(char) in ("W", "F") else 1


def width(line):
    return sum(map(cell_width, SGR.sub("", line)))


def fit(line, columns):
    if width(line) <= columns:
        return line
    remaining = columns - 1
    parts = []
    for part in SGR_PARTS.split(line):
        if SGR.fullmatch(part):
            parts.append(part)
            continue
        for char in part:
            remaining -= cell_width(char)
            if remaining < 0:
                return "".join(parts) + "…" + RESET
            parts.append(char)
    return "".join(parts)


def render_box(lines, columns):
    result = []
    border_color = ""
    for line in lines:
        text = SGR.sub("", line)
        rule = RULE.fullmatch(text)
        if rule:
            border_color = line[:line.index(rule[1])]
            result.append(f"{border_color}{rule[1]}{'─' * (columns - 2)}{rule[2]}{RESET}")
        elif text.startswith("│"):
            row = fit(line, columns - 2)
            result.append(f"{row}{' ' * (columns - 1 - width(row))}{border_color}│{RESET}")
    return result


def natural_box_width(specs):
    return max((width(row) + 2 for row in specs if SGR.sub("", row).startswith("│")),
               default=3)


def choose_logo(state_dir, logo):
    if logo is None:
        try:
            with open(os.path.join(state_dir, "fastfetch-logo")) as saved:
                logo = saved.read().strip()
        except OSError:
            logo = "arch"
    if logo == "random":
        import random

        return random.choice(TEXT_LOGOS)
    return logo if logo in (*TEXT_LOGOS, "none") else "arch"


def logo_options(logo):
    if logo == "none":
        return ["--logo-type", "none"]
    art = os.path.join(os.path.dirname(os.path.realpath(__file__)), "art", f"{logo}.txt")
    if os.path.isfile(art):
        return ["--file", art]
    return ["--logo-type", "small", "--logo", "arch"]


def small_logo(art):
    color = "".join(SGR.findall(art[0])[:-1])
    return [f"{color}{line}{RESET}" for line in ("   /\\", "  /  \\", " /_/\\_\\")]


def compose(art, specs, columns, rows):
    art_width = max(map(width, art), default=0)
    if art_width > columns:
        art = small_logo(art) if columns >= 7 else []
        art_width = max(map(width, art), default=0)
    box_width = natural_box_width(specs)
    if art and art_width + 3 + box_width <= columns:
        box = render_box(specs, box_width)
        if max(len(art), len(box)) <= rows:
            return [
                f"{logo}{' ' * (art_width + 3 - width(logo))}{box[i]}" if i < len(box) else logo
                for i, logo in enumerate(art + [""] * max(0, len(box) - len(art)))
            ]

    box_width = min(box_width, columns)
    box = render_box(specs, box_width)
    if len(box) + (len(art) + 1 if art else 0) <= rows:
        return [*art, "", *box] if art else box

    # Keep the full art if removing the dividers lets it fit above the box.
    compact = render_box([line for line in specs if not SGR.sub("", line).startswith("├")],
                         box_width)
    if art and len(art) + len(compact) + 1 <= rows:
        return [*art, "", *compact]
    if len(box) + 4 > rows:
        box = compact
    if art and columns >= 7 and len(box) + 4 <= rows:
        return [*small_logo(art), "", *box]
    if len(box) > rows:
        return [*box[:rows - 1], box[-1]] if rows >= 3 else []
    return box


def capture(logo, greeting):
    import subprocess

    state = os.path.expanduser("~/.local/state/theme")
    config = os.path.join(state, "fastfetch.jsonc")
    command = ["fastfetch", "--pipe", "false"]
    if greeting:
        command += ["--processing-timeout", "50"]
    if os.path.isfile(config):
        command += ["--config", config, *logo_options(choose_logo(state, logo)), "--logo-position", "top",
                    "--logo-padding-top", "0", "--logo-padding-left", "0",
                    "--logo-padding-right", "0", "--logo-padding-bottom", "0"]
    else:
        command += ["--logo-type", "none"]
    # Fastfetch can skip this renderer when detecting the actual shell.
    result = subprocess.run(command, capture_output=True,
                            env={**os.environ, "FFTS_IGNORE_PARENT": "1"})
    if result.returncode:
        sys.stderr.write(result.stderr.decode(errors="replace"))
        sys.exit(result.returncode)
    return result.stdout.decode(errors="replace")


def layout(output, columns, rows):
    first_rule = TOP_RULE.search(output)
    if not first_rule or columns < 4:
        return "\n".join(fit(line, columns) for line in output.splitlines()[:rows])
    logo_output = output[:first_rule.start()]
    specs = output[first_rule.start():].splitlines()
    art = [line for line in logo_output.splitlines() if width(line) > 0]
    return "\n".join(compose(art, specs, columns, max(0, rows - 4)))


def main():
    from getopt import GetoptError, gnu_getopt

    usage = "Usage: render.py [--columns N] [--lines N] [--logo NAME] [--snapshot | --layout]"
    try:
        options, remaining = gnu_getopt(sys.argv[1:], "h", [
            "help", "columns=", "lines=", "logo=", "snapshot", "layout",
        ])
        if remaining:
            raise ValueError(f"unexpected argument: {remaining[0]}")
        args = dict(options)
        if "-h" in args or "--help" in args:
            print(usage)
            return
        columns = int(args.get("--columns", 0))
        rows = int(args.get("--lines", 0))
        snapshot = "--snapshot" in args
        from_stdin = "--layout" in args
        if snapshot and from_stdin:
            raise ValueError("choose either --snapshot or --layout")
    except (GetoptError, ValueError) as error:
        sys.exit(f"{usage}\n{error}")

    if not columns or not rows:
        screen_columns, screen_rows = terminal_size()
        columns = columns or screen_columns
        rows = rows or screen_rows

    output = sys.stdin.read() if from_stdin else capture(args.get("--logo"), snapshot)
    # A spare cell keeps the right edge from triggering terminal autowrap.
    rendered = layout(output, max(1, columns - 1), max(0, rows))
    if snapshot:
        sys.stdout.write(f"{output}\0{rendered}\0")
    else:
        print(rendered)

if __name__ == "__main__":
    main()
