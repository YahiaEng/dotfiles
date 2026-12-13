"""Show the text pointer over the editable cells of a local Codex composer."""

import os
from weakref import WeakKeyDictionary

from kitty.fast_data_types import add_timer

owned = WeakKeyDictionary()


def runs_codex(window):
    try:
        group = os.tcgetpgrp(window.child.child_fd)
        return os.path.basename(os.readlink(f"/proc/{group}/exe")) == "codex"
    except (OSError, TypeError):
        return False


def over_composer(screen, mouse):
    if not mouse or screen.scrolled_by or not screen.cursor_visible:
        return False
    caret = screen.cursor
    if caret.x >= screen.columns or caret.y >= screen.lines:
        return False
    x, y = mouse["cell_x"], mouse["cell_y"]
    line = screen.line(caret.y)
    background = line.cursor_from(caret.x).bg
    if not background:
        return False

    # Codex paints padding above and below the draft. Anchor on the live
    # caret so an earlier user message with the same fill cannot match.
    left = caret.x
    while left and line.cursor_from(left - 1).bg == background:
        left -= 1
    if x < left + 2 or x + 1 >= screen.columns:
        return False
    top = caret.y
    while top >= 0:
        line = screen.line(top)
        marker = line.cursor_from(left)
        if marker.bg != background:
            return False
        if line[left] in ("›", "»", "!") and marker.bold:
            break
        top -= 1
    if top < 0 or y < top or y + 1 >= screen.lines:
        return False
    # The last colored row is bottom padding. A neighboring pane or
    # right-hand margin can also end the editable cells on this row.
    for row in range(top, y + 2):
        if screen.line(row).cursor_from(left).bg != background:
            return False
    line = screen.line(y)
    return all(line.cursor_from(col).bg == background for col in range(left, x + 2))


def write_shape(window, shape):
    # Feeding OSC 22 through terminal output makes Kitty update the OS pointer
    # immediately, including when the mouse stays still across a redraw.
    fd = os.open(os.ptsname(window.child.child_fd), os.O_WRONLY | os.O_NOCTTY | os.O_NONBLOCK)
    try:
        os.write(fd, b"\x1b]22;" + shape.encode("ascii") + b"\x1b\\")
    finally:
        os.close(fd)


def on_load(boss, data):
    def refresh(_):
        window = boss.active_window
        delay = 0.4
        try:
            if window and runs_codex(window):
                delay = 0.05
                current = window.screen.current_pointer_shape()
                if current in ("0", "default", "text"):
                    desired = "text" if over_composer(window.screen, window.current_mouse_position()) else "default"
                    if desired != current:
                        write_shape(window, desired)
                        owned[window] = desired
            elif window and window in owned:
                if window.screen.current_pointer_shape() == owned[window]:
                    write_shape(window, "")
                del owned[window]
        except (OSError, TypeError):
            # The foreground process or its PTY can disappear between checks.
            pass
        finally:
            add_timer(refresh, delay, False)

    add_timer(refresh, 0.1, False)
