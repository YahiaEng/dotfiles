"""Render terminal-specific colours for palettes with a separate terminal stock."""
import json
import re

ANSI_NAMES = ("Black", "Red", "Green", "Yellow", "Blue", "Magenta", "Cyan", "White")
PALETTES = {
    "home-computer": {
        "background": "#192326", "foreground": "#edf1e8", "selection": "#36555e",
        "orange": "#ecac82",
        "ansi": (
            "#889b9c", "#ef918a", "#a8cf9a", "#e0c47c", "#99bdec", "#d5addd", "#97ccc7", "#dde5df",
            "#aab9b7", "#ffada6", "#bde1af", "#f2d895", "#b1d2fc", "#e9c2ee", "#aee3df", "#f2f5ee",
        ),
    },
    "paper": {
        "background": "#b9a78d", "foreground": "#211c16", "selection": "#cdb897",
        "orange": "#63331d",
        "ansi": (
            "#2c271f", "#67231a", "#244021", "#553311", "#1e3656", "#502c42", "#164047", "#403529",
            "#45392e", "#581a14", "#163814", "#492b04", "#192b47", "#48233a", "#11383e", "#241e16",
        ),
    },
}


def render(out, palette):
    stock = PALETTES[palette]
    background, foreground, selection, ansi = (
        stock["background"], stock["foreground"], stock["selection"], stock["ansi"]
    )
    kitty = {
        "foreground": foreground,
        "background": background,
        "background_opacity": "1.0",
        "cursor": ansi[4],
        "cursor_text_color": background,
        "selection_foreground": foreground,
        "selection_background": selection,
    }
    kitty.update({f"color{index}": value for index, value in enumerate(ansi)})
    path = out / "kitty.conf"
    path.write_text("\n".join(f"{key} {value}" for key, value in kitty.items()) + "\n")

    fish_values = {
        "fish_color_command": ansi[4],
        "fish_color_keyword": ansi[4],
        "fish_color_param": ansi[6],
        "fish_color_option": ansi[3],
        "fish_color_quote": ansi[2],
        "fish_color_operator": ansi[5],
        "fish_color_redirection": ansi[3],
        "fish_color_end": foreground,
        "fish_color_error": ansi[1],
        "fish_color_comment": ansi[0],
        "fish_color_autosuggestion": ansi[0],
        "fish_color_search_match": f"--background={selection}",
        "fish_color_selection": f"--background={selection}",
        "fish_pager_color_prefix": ansi[4],
        "fish_pager_color_completion": foreground,
        "fish_pager_color_description": ansi[0],
        "fish_pager_color_selected_background": f"--background={selection}",
    }
    (out / "fish-colors.fish").write_text(
        "\n".join(f"set -g {key} '{value}'" for key, value in fish_values.items()) + "\n"
    )

    zellij = out / "zellij.kdl"
    head, block, tail = zellij.read_text().partition("themes {\n")
    if block:
        start, rice, end = tail.partition("    rice {\n")
        lines, close, rest = end.partition("\n    }")
        if rice and close:
            zellij_colors = dict(zip((name.lower() for name in ANSI_NAMES), ansi[:8]))
            zellij_colors.update(fg=foreground, bg=background, orange=stock["orange"])
            lines = re.sub(r'(?m)^(\s+)(\w+) "#[0-9a-fA-F]{6}"$',
                           lambda line: f'{line[1]}{line[2]} "{zellij_colors[line[2]]}"'
                           if line[2] in zellij_colors else line[0], lines)
            zellij.write_text(head + block + start + rice + lines + close + rest)

    codium = out / "vscodium.json"
    settings = json.loads(codium.read_text())
    workbench = settings["workbench.colorCustomizations"]
    workbench.update({
        "terminal.background": background,
        "terminal.foreground": foreground,
        "terminal.selectionBackground": selection,
        "terminalCursor.foreground": ansi[4],
        "terminalCursor.background": background,
    })
    for index, color in enumerate(ansi):
        key = ("Bright" if index >= 8 else "") + ANSI_NAMES[index % 8]
        workbench["terminal.ansi" + key] = color
    codium.write_text(json.dumps(settings, indent=2) + "\n")

    fastfetch = out / "fastfetch.jsonc"
    info = json.loads(fastfetch.read_text())
    info["logo"]["color"] = dict(enumerate((ansi[4], ansi[6], ansi[3], ansi[5], ansi[1],
                                             ansi[2], foreground, ansi[0], ansi[14]), start=1))
    info["display"]["color"].update(keys=ansi[6], title=ansi[4], output=foreground, separator=ansi[0])
    for module in info["modules"]:
        if module["type"] == "custom" and "outputColor" in module:
            module["outputColor"] = ansi[0]
    fastfetch.write_text(json.dumps(info, ensure_ascii=False, indent=4) + "\n")

    fzf = out / "fzf-colors.conf"
    fzf_values = {
        "FG": foreground, "BG_PLUS": selection, "FG_PLUS": foreground, "HL": ansi[3],
        "HL_PLUS": ansi[11], "INFO": ansi[6], "PROMPT": ansi[4], "POINTER": ansi[3],
        "MARKER": ansi[3], "SPINNER": ansi[3], "HEADER": ansi[6], "BORDER": ansi[0],
    }
    fzf.write_text(re.sub(r'(?m)^FZF_COLOR_(\w+)="[^"]*"$',
                         lambda line: f'FZF_COLOR_{line[1]}="{fzf_values[line[1]]}"'
                         if line[1] in fzf_values else line[0], fzf.read_text()))
