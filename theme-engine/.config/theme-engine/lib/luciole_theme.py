"""Render Luciole colors and freedesktop icon themes from an Atlas palette."""

import hashlib
import json
import os
from pathlib import Path
import sys

import luciole_icon_art as art
import luciole_platform_icons
from starship_prompt import luminance


STYLES = {
    "atlas": "Atlas",
    "home-computer": "Home Computer",
    "pixel-quest": "Pixel Quest",
    "windows": "Windows",
    "macos": "macOS",
    "paper": "Paper",
}

COLOR_ROLES = {
    "primary": "primary", "on_primary": "onPrimary",
    "primary_container": "primaryContainer", "on_primary_container": "onPrimaryContainer",
    "secondary": "secondary", "on_secondary": "onSecondary",
    "secondary_container": "secondaryContainer", "on_secondary_container": "onSecondaryContainer",
    "tertiary": "tertiary", "on_tertiary": "onTertiary",
    "tertiary_container": "tertiaryContainer", "on_tertiary_container": "onTertiaryContainer",
    "error": "error", "on_error": "onError",
    "error_container": "errorContainer", "on_error_container": "onErrorContainer",
    "surface": "surface", "surface_container_low": "surfaceContainerLow",
    "surface_container": "surfaceContainer", "surface_container_high": "surfaceContainerHigh",
    "surface_container_highest": "surfaceContainerHighest",
    "on_surface": "onSurface", "on_surface_variant": "onSurfaceVariant",
    "outline_variant": "outlineVariant", "hover": "tertiary", "on_hover": "onTertiary",
    "shadow": "shadow", "scrim": "scrim",
}

# Context, base shape, glyph, and icon-theme aliases.
ICONS = (
    ("places", "folder", "", "folder inode-directory folder-closed"),
    ("places", "folder-open", "", "folder-open"),
    ("places", "folder", "home", "user-home folder-home"),
    ("places", "folder", "download", "folder-download folder-downloads"),
    ("places", "folder", "text", "folder-documents"),
    ("places", "folder", "image", "folder-pictures"),
    ("places", "folder", "audio", "folder-music"),
    ("places", "folder", "video", "folder-videos"),
    ("places", "folder", "desktop", "user-desktop folder-desktop"),
    ("places", "folder", "share", "folder-publicshare"),
    ("places", "folder", "remote", "folder-remote"),
    ("places", "folder", "template", "folder-templates"),
    ("places", "folder", "code", "folder-development"),
    ("places", "folder", "projects", "folder-projects"),
    ("places", "folder", "star", "folder-favorites user-bookmarks starred"),
    ("places", "trash", "", "user-trash"),
    ("places", "trash-full", "", "user-trash-full"),
    ("devices", "drive", "", "drive-harddisk drive-harddisk-system"),
    ("devices", "usb", "", "drive-removable-media drive-removable-media-usb media-flash"),
    ("devices", "network", "", "drive-harddisk-network network-server"),
    ("devices", "workgroup", "", "network network-workgroup"),
    ("devices", "computer", "", "computer"),
    ("devices", "optical", "", "drive-optical media-optical"),
    ("mimetypes", "file", "", "application-x-generic application-x-zerosize application-octet-stream unknown"),
    ("mimetypes", "file", "text", "text-x-generic text-plain x-office-document"),
    ("mimetypes", "file", "markdown", "text-markdown"),
    ("mimetypes", "file", "image", "image-x-generic image-png image-jpeg image-svg+xml image-webp image-gif image-avif image-bmp image-tiff"),
    ("mimetypes", "file", "audio", "audio-x-generic audio-mpeg audio-flac audio-ogg audio-x-wav audio-vnd.wave audio-opus audio-mp4"),
    ("mimetypes", "file", "video", "video-x-generic video-mp4 video-webm video-x-matroska video-quicktime video-mpeg"),
    ("mimetypes", "file", "zip", "package-x-generic application-x-generic-archive application-zip application-x-7z-compressed application-x-tar application-gzip application-x-compressed-tar application-zstd application-vnd.rar"),
    ("mimetypes", "file", "pdf", "application-pdf application-x-pdf"),
    ("mimetypes", "file", "code", "text-x-script text-x-shellscript text-x-python text-x-source text-x-c text-x-c++src text-x-lua"),
    ("mimetypes", "file", "data", "application-json"),
    ("mimetypes", "file", "terminal", "application-x-executable"),
    ("mimetypes", "file", "table", "x-office-spreadsheet text-csv"),
    ("mimetypes", "file", "presentation", "x-office-presentation"),
    ("mimetypes", "file", "desktop", "application-x-desktop"),
    ("mimetypes", "file", "type", "font-x-generic application-x-font-ttf font-ttf font-otf"),
)

def mix(first, second, weight):
    channels = [round(int(first[i:i+2], 16) * (1 - weight) + int(second[i:i+2], 16) * weight)
                for i in (1, 3, 5)]
    return "#" + "".join(f"{channel:02x}" for channel in channels)


def selection_colors(palette):
    # Luciole uses the surface text colors for selected names and metadata.
    # Some Atlas palettes use their primary container for high-contrast
    # buttons with a different foreground. Soften those fills against the
    # browser surface before using them as selection backgrounds.
    original = palette["primaryContainer"]
    foregrounds = [luminance(palette[key]) for key in ("onSurface", "onSurfaceVariant")]
    for step in range(11):
        background = mix(original, palette["surface"], step / 10)
        level = luminance(background)
        if all((max(level, fg) + .05) / (min(level, fg) + .05) >= 4.5 for fg in foregrounds):
            if step:
                return {"primary_container": background, "on_primary_container": palette["onSurface"]}
            return {}
    return {"primary_container": palette["surface"], "on_primary_container": palette["onSurface"]}


def render(out):
    palette = json.loads((out / "palette.json").read_text())
    dark = (out / "mode").read_text().strip() == "dark"
    colors = {key: palette[role] for key, role in COLOR_ROLES.items()}
    colors.update(selection_colors(palette))
    entries = "\n".join(f'{key} = "{value}"' for key, value in colors.items())
    (out / "luciole-colors.toml").write_text(f"[colors]\n{entries}\n")

    data = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share") / "icons"
    metadata = Path.home() / ".local/state/theme/luciole-icons.json"
    digest = hashlib.sha256(Path(__file__).read_bytes())
    for module in (art, luciole_platform_icons):
        digest.update(Path(module.__file__).read_bytes())
    digest.update(bytes([dark]))
    key = digest.hexdigest()
    try:
        previous = json.loads(metadata.read_text())
    except (FileNotFoundError, ValueError):
        previous = {}
    names = [str(Path(f"Atlas-Files-{style}") / "scalable" / context / f"{name}.svg")
             for style in STYLES for context, _, _, names in ICONS for name in names.split()]
    names.extend(f"Atlas-Files-{style}/index.theme" for style in STYLES)
    (out / "luciole-icons.json").write_text(json.dumps({"key": key}) + "\n")
    if previous.get("key") == key and all((data / name).is_file() for name in names):
        return

    contexts = {"places": "Places", "devices": "Devices", "mimetypes": "MimeTypes"}
    directories = ",".join(f"scalable/{name}" for name in contexts)
    for style, title in STYLES.items():
        directory = out / "file-icons" / f"Atlas-Files-{style}"
        index = (f"[Icon Theme]\nName={title} Files\nInherits=Papirus,hicolor\nDirectories={directories}\n")
        for name, context in contexts.items():
            (directory / "scalable" / name).mkdir(parents=True, exist_ok=True)
            index += f"\n[scalable/{name}]\nSize=48\nType=Scalable\nMinSize=8\nMaxSize=512\nContext={context}\n"
        (directory / "index.theme").write_text(index)
        for context, shape, glyph, names in ICONS:
            image = art.render_icon(style, context, shape, glyph, dark)
            for name in names.split():
                (directory / "scalable" / context / f"{name}.svg").write_text(image)


if __name__ == "__main__":
    render(Path(sys.argv[1]))
