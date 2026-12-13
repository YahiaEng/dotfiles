"""Render the desktop prompt against the staged terminal palette."""

import json
import tomllib


RUNTIMES = (
    "c", "cpp", "rust", "golang", "nodejs", "bun", "php", "java", "kotlin", "haskell", "python",
)
ENVIRONMENTS = ("docker_context", "conda", "pixi", "nix_shell", "direnv")
CONTEXT = "".join(f"${name}" for name in RUNTIMES + ENVIRONMENTS)

LAYOUTS = {
    "pixel-quest": (
        "[▐](prompt_accent)$directory[▌ ](prompt_accent)$git_branch$git_status" + CONTEXT
        + "$status$line_break$character", "▸",
    ),
    "windows": ("$directory$git_branch$git_status" + CONTEXT + "$status$character", ">"),
    "macos": ("$directory$git_branch$git_status" + CONTEXT + "$status$character", "❯"),
    "home-computer": (
        r"[┌─\[](prompt_muted)$directory[\]─ ](prompt_muted)"
        + "$git_branch$git_status" + CONTEXT + "$status$line_break[└─](prompt_muted)$character", ">",
    ),
    "paper": (
        "[─ ](prompt_muted)$directory$git_branch$git_status" + CONTEXT
        + "$status$line_break[── ](prompt_muted)$character", "›",
    ),
}


def luminance(color):
    channels = [int(color[index:index + 2], 16) / 255 for index in (1, 3, 5)]
    linear = [value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4
              for value in channels]
    return sum(value * weight for value, weight in zip(linear, (0.2126, 0.7152, 0.0722)))


def readable(preferred, alternate, background):
    def contrast(foreground):
        levels = sorted((luminance(foreground), luminance(background)))
        return (levels[1] + 0.05) / (levels[0] + 0.05)

    for foreground in (preferred, alternate):
        if contrast(foreground) >= 4.5:
            return foreground
    return max(("#000000", "#ffffff"), key=contrast)


def render(out, base, desktop):
    config = tomllib.loads(base.read_text())
    colors = tomllib.loads((out / "starship.toml").read_text())["palettes"]["matugen"]
    terminal = dict(line.split(None, 1) for line in (out / "kitty.conf").read_text().splitlines()
                    if line.startswith(("foreground ", "background ")))
    foreground, background = terminal["foreground"], terminal["background"]
    for role, preferred in (("accent", "primary"), ("muted", "outline"), ("error", "error")):
        colors[f"prompt_{role}"] = readable(colors[preferred], foreground, background)
    config["status"] = {"disabled": False, "style": "bold fg:prompt_error",
                        "format": "[exit $status]($style) "}
    config["python"]["format"] = r'[ $symbol ($version) (\($virtualenv\)) ]($style)'

    if desktop == "atlas":
        config["format"] = config["format"].replace("$line_break", "$status$line_break")
        config["format"] = config["format"].replace("$pixi", "$pixi$nix_shell$direnv")
        for role in ("primary", "primary_container", "secondary", "secondary_container",
                     "tertiary", "tertiary_container"):
            key = f"on_{role}"
            colors[key] = readable(colors[key], foreground, colors[role])
        for key in config["character"]:
            if key.endswith("_symbol"):
                glyph = "" if key in ("success_symbol", "error_symbol") else ""
                role = "error" if key == "error_symbol" else "accent"
                config["character"][key] = f"[{glyph}](bold fg:prompt_{role})"
    else:
        config["format"], glyph = LAYOUTS[desktop]
        config["directory"] = {
            "style": "bold fg:prompt_accent", "format": "[$path]($style) ",
            "truncation_length": 3, "truncation_symbol": "../",
        }
        config["git_branch"] = {"style": "fg:prompt_muted", "format": "[git:$branch]($style) "}
        config["git_status"].update(style="fg:prompt_muted", format="([$all_status$ahead_behind]($style) )")
        for name in RUNTIMES + ENVIRONMENTS:
            config[name] = {"symbol": name + " ", "style": "fg:prompt_muted"}
        config["python"]["format"] = r'[$symbol($version )(\($virtualenv\) )]($style)'
        config["character"] = {
            "success_symbol": f"[{glyph}](bold fg:prompt_accent)",
            "error_symbol": f"[{glyph}](bold fg:prompt_error)",
            "vimcmd_symbol": "[<](fg:prompt_muted)",
        }
        if desktop == "windows":
            config["directory"]["style"] = "bold fg:on_prompt_accent bg:prompt_accent"
            config["directory"]["format"] = "[ $path ]($style) "
        elif desktop == "pixel-quest":
            config["directory"]["style"] = "fg:on_prompt_accent bg:prompt_accent"
        if desktop in ("windows", "pixel-quest"):
            colors["on_prompt_accent"] = readable(background, foreground, colors["prompt_accent"])
        if desktop in ("home-computer", "pixel-quest"):
            config["directory"]["format"] = "[$path]($style)"

    config["palettes"] = {"matugen": colors}
    lines = []

    def write(table, prefix=""):
        if prefix:
            lines.append(f"\n[{prefix}]")
        for key, value in table.items():
            if not isinstance(value, dict):
                lines.append(f"{json.dumps(key)} = {json.dumps(value, ensure_ascii=False)}")
        for key, value in table.items():
            if isinstance(value, dict):
                write(value, f"{prefix}.{key}" if prefix else key)

    write(config)
    (out / "starship-prompt.toml").write_text("\n".join(lines) + "\n")
