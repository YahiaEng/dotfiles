"""Prepare appearance selections while theme-apply holds its normal lock."""
import json
import os
import subprocess
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import quest_widgets
import codium_settings
import terminal_palette
import starship_prompt
import typography

HOME = Path.home()
ENGINE = Path(__file__).resolve().parents[1]
STATE = HOME / ".local/state/theme"
WALLS = HOME / "Pictures/Wallpapers"
ASSETS = HOME / ".config/quickshell/assets"
DESKTOPS = ("atlas", "pixel-quest", "windows", "macos", "home-computer", "paper")


def read(path, fallback):
    return json.loads(path.read_text()) if path.is_file() else fallback


def line(path, fallback=""):
    return path.read_text().strip() if path.is_file() else fallback


def selection():
    prefs = read(HOME / ".local/state/quickshell/prefs.json", {})
    app = read(STATE / "appearance.json", {})
    current = STATE / "current.jpg"
    palette = line(STATE / "current-theme", "catppuccin")
    remembered = line(STATE / "last-wallpaper" / palette)
    source = current.resolve() if current.is_file() else None
    catalog_wall = WALLS / palette / remembered
    if source and catalog_wall.is_file() and catalog_wall.resolve() == source:
        source = catalog_wall
    return dict(style=app.get("style", "atlas"),
                sound=app.get("sound", prefs.get("sound", {}).get("profile", "atlas")),
                palette=palette, cursor=read(STATE / "cursor.json", {}).get("style", "facet"),
                wallpaper=str(source) if source else "",
                remembered=remembered,
                live=line(HOME / ".cache/wallpaper-visibility.d/.selection"))


def manifests():
    return {name: json.loads((ENGINE / "desktops" / (name + ".json")).read_text()) for name in DESKTOPS}


def legacy_desktop(style, prefs):
    if style == "pixel":
        return "pixel-quest"
    return {"dock": "macos", "taskbar": "windows"}.get(prefs.get("bar", {}).get("layout"), "atlas")


def compatible(target, manifest):
    for key in ("cursor", "sound"):
        allowed = manifest[key + "s"]
        if target.get(key) not in allowed:
            target[key] = allowed[0]
    target["style"] = "pixel" if manifest["id"] == "pixel-quest" else "atlas"
    return target


def without_legacy_motion(values):
    return {key: value for key, value in values.items() if key != "motion"}


def plan(action, value):
    catalog = manifests()
    app = read(STATE / "appearance.json", {})
    prefs = read(HOME / ".local/state/quickshell/prefs.json", {})
    old = selection()
    active = app.get("desktop") or legacy_desktop(old["style"], prefs)
    memory = {name: without_legacy_motion(values) for name, values in app.get("desktops", {}).items()}
    if not app.get("desktop"):
        # Retain legacy choices even if another desktop owns them.
        for key in ("sound", "cursor"):
            for owner, spec in catalog.items():
                if old[key] in spec[key + "s"]:
                    memory.setdefault(owner, {})[key] = old[key]
    old["autoHide"] = memory.get(active, {}).get("autoHide", prefs.get("bar", {}).get("autohideDock", False))
    for key, legacy in (("orientation", line(HOME / ".local/state/quickshell/bar-orientation", "horizontal")),
                        ("shape", prefs.get("bar", {}).get("shape", "pacman")),
                        ("material", prefs.get("appearance", {}).get("windowMaterial"))):
        allowed = catalog[active][key + "s"]
        choice = memory.get(active, {}).get(key, legacy)
        old[key] = choice if choice in allowed else allowed[0]
    if not app.get("desktop") and active != "atlas":
        memory.setdefault("atlas", {})["orientation"] = line(HOME / ".local/state/quickshell/bar-orientation", "horizontal")
    if not app.get("desktop") and prefs.get("bar", {}).get("shape") in catalog["atlas"]["shapes"]:
        memory.setdefault("atlas", {})["shape"] = prefs["bar"]["shape"]
    memory[active] = compatible(old.copy(), catalog[active])
    previous = without_legacy_motion(app["previous"]) if app.get("previous") else None
    if previous and "desktop" not in previous:
        previous = dict(previous, desktop=legacy_desktop(previous.get("style"), prefs))
    destination = active
    if action == "--restore" and previous:
        destination = previous["desktop"]
        memory[destination] = previous
        previous = None
    elif action in ("--desktop", "--style", "--preset"):
        destination = {"pixel": "pixel-quest"}.get(value, value) if action == "--style" else value
        if destination not in catalog or (action == "--preset" and destination != "pixel-quest"):
            raise ValueError("unknown desktop: " + value)
        if destination == "pixel-quest" and destination != active and not previous:
            previous = dict(memory[active], desktop=active)
    elif action not in ("--resume", "--palette", "--sound", "--cursor", "--material", "--shape", "--orientation", "--autohide", "--font"):
        raise ValueError("invalid appearance selection or no previous appearance")
    spec = catalog[destination]
    target = {
        "autoHide": False, "orientation": spec["orientations"][0], "shape": spec["shapes"][0],
        "material": spec["materials"][0], "palette": spec["palette"],
        "wallpaper": str(WALLS / spec["palette"] / spec["wallpaper"]),
        "remembered": spec["wallpaper"], "live": "",
    }
    target.update(memory.get(destination, {}))
    compatible(target, spec)
    if action == "--palette":
        target["palette"] = value
    if action in ("--shape", "--orientation") and destination != "atlas":
        raise ValueError("Bar shape and orientation belong to Atlas")
    if action == "--autohide":
        if value not in ("true", "false") or (value == "true") not in spec["autoHideOptions"] or spec["layout"] == "rails":
            raise ValueError("This desktop does not offer that auto-hide setting")
        target["autoHide"] = value == "true"
    elif action in ("--sound", "--cursor", "--material", "--shape", "--orientation"):
        key = action[2:]
        if value not in spec[key + "s"]:
            owner = next((m["name"] for m in catalog.values() if value in m[key + "s"]), None)
            raise ValueError(f"{value} belongs to {owner}" if owner else f"unknown {key}: {value}")
        target[key] = value
    if action != "--palette" and target["wallpaper"] and not Path(target["wallpaper"]).is_file():
        default_wallpaper = WALLS / target["palette"] / spec["wallpaper"]
        target.update(wallpaper=str(default_wallpaper) if default_wallpaper.is_file() else "",
                      remembered=spec["wallpaper"] if default_wallpaper.is_file() else "", live="")
    memory[destination] = target.copy()
    preserve_wallpaper = (action == "--palette" and old["palette"] == value
                          and not app.get("desktop") and bool(old["wallpaper"]))
    if destination == "pixel-quest" and action in ("--desktop", "--preset", "--style"):
        from PIL import Image
        with Image.open(target["wallpaper"] or WALLS / spec["palette"] / spec["wallpaper"]) as wallpaper:
            wallpaper.verify()
        for asset in ("quest-cursor.svg", "sounds/pixel/index.theme"):
            if not (ASSETS / asset).is_file():
                raise ValueError(f"missing preset asset: {asset}")
    samples = read(ASSETS / "sounds/cues.json", {}).get(target["sound"])
    if not samples or len(samples) != 11:
        raise ValueError(f"missing sound family: {target['sound']}")
    for filename in samples.values():
        path = ASSETS / "sounds" / filename
        with path.open("rb") as sample:
            if sample.read(4) != b"OggS":
                raise ValueError(f"invalid sound: {path}")
    return target | {"fontChoice": value if action == "--font" else line(STATE / "font-choice"),
                     "preserveWallpaper": preserve_wallpaper, "previous": previous, "desktop": destination, "desktops": memory, "manifest": spec}


def stage_selection(out):
    app = read(STATE / "appearance.json", {})
    if app.pop("restoreWidgets", False):
        for key in ("qtBefore", "qtEnvBefore", "iconsBefore"):
            app.pop(key, None)
    if "ATLAS_APPEARANCE_PLAN" in os.environ:
        target = read(Path(os.environ["ATLAS_APPEARANCE_PLAN"]), {})
        app.update({key: target[key] for key in ("style", "sound", "previous", "desktop", "desktops", "manifest")})
    else:
        target = {"fontChoice": line(STATE / "font-choice")}
    desktop = app.get("desktop", "atlas")
    spec = target.get("manifest") or manifests()[desktop]
    app["manifest"] = spec
    fonts = spec["fonts"].copy()
    if desktop == "atlas" and target["fontChoice"]:
        fonts["mono"] = fonts["readout"] = target["fontChoice"]
    app["profile"] = typography.resolve(fonts, desktop)
    pixel = app.get("style") == "pixel"
    if app.get("sound") in ("pixel", "windows", "macos") and "systemSoundBefore" not in app:
        before = None
        if os.environ.get("DBUS_SESSION_BUS_ADDRESS"):
            result = subprocess.run(["gsettings", "get", "org.gnome.desktop.sound", "theme-name"],
                                    capture_output=True, text=True)
            if result.returncode == 0:
                before = result.stdout.strip()
        app["systemSoundBefore"] = before
    elif app.get("sound") not in ("pixel", "windows", "macos") and "systemSoundBefore" in app:
        app["restoreSystemSound"] = app.pop("systemSoundBefore")
    else:
        app.pop("restoreSystemSound", None)
    # Wayland GTK reads the WM preference ahead of settings.ini. Keep the
    # user's override distinct from an unset key so reset restores defaults.
    app.pop("restoreButtonLayout", None)
    if desktop == "macos":
        if "buttonLayoutBefore" not in app and os.environ.get("DBUS_SESSION_BUS_ADDRESS"):
            from gi.repository import Gio
            schema = "org.gnome.desktop.wm.preferences"
            source = Gio.SettingsSchemaSource.get_default()
            if source and source.lookup(schema, True):
                value = Gio.Settings.new(schema).get_user_value("button-layout")
                app["buttonLayoutBefore"] = value.get_string() if value else None
    elif "buttonLayoutBefore" in app:
        app["restoreButtonLayout"] = app.pop("buttonLayoutBefore")
    if pixel and "qtBefore" not in app:
        app["qtBefore"] = quest_widgets.choose()
        app["qtEnvBefore"] = os.environ.get("QT_STYLE_OVERRIDE", "")
        try:
            settings = codium_settings.settings(HOME / ".config/VSCodium/User/settings.json")
        except ValueError:
            settings = {}
        app["iconsBefore"] = settings.get("workbench.productIconTheme")
    if not pixel and "qtBefore" in app:
        app["restoreWidgets"] = True
    (out / "appearance.json").write_text(json.dumps(app) + "\n")
    return app


def editor_fonts(source, app):
    codium = read(source, {})
    mono = app["profile"]["fonts"]["mono"]
    codium["editor.fontFamily"] = f"'{mono}', 'Fira Code', monospace"
    codium["terminal.integrated.fontFamily"] = mono
    return codium


def stage(out):
    app = read(out / "appearance.json", {})
    colors = read(out / "palette.json", {})
    def append(name, content):
        with (out / name).open("a") as f:
            f.write("\n" + content + "\n")
    spec = app.get("manifest") or manifests()[app.get("desktop", "atlas")]
    palette = app.get("desktops", {}).get(app.get("desktop"), {}).get("palette")
    if spec:
        radius = spec["cornerRadius"]
        append("mango-motion.conf", f"border_radius={radius}")
        append("umbriel-motion.toml", f"[appearance]\ncorner_radius = {radius}")
        append("niri.kdl", f"window-rule {{ geometry-corner-radius {radius}; clip-to-geometry true; }}")
        tokens = out / "hyprland-tokens.lua"
        appearance_tokens = f"    corner_radius = {radius},"
        if palette == "paper":
            appearance_tokens += "\n    opaque_terminal = true,"
        tokens.write_text(tokens.read_text().replace("return {", "return {\n" + appearance_tokens, 1))
    if palette in terminal_palette.PALETTES:
        terminal_palette.render(out, palette)
    starship_prompt.render(out, HOME / ".config/starship_base.toml", spec["prompt"])
    codium = editor_fonts(out / "vscodium.json", app)
    # Plain GTK applications also need explicit CSS on their standard surfaces.
    controls = """
window.background, dialog {
    background-color: %(background)s;
    color: %(onBackground)s;
}
headerbar {
    background-color: %(surface)s;
    color: %(onSurface)s;
}
popover > contents, menu {
    background-color: %(surface)s;
    color: %(onSurface)s;
}
notebook > stack, scrolledwindow > viewport, list, listview, treeview, columnview, textview > text {
    background-color: %(surface)s;
    color: %(onSurface)s;
}
notebook > header {
    background-color: %(surfaceVariant)s;
    color: %(onSurfaceVariant)s;
}
notebook > header tab:checked {
    background-color: %(secondaryContainer)s;
    color: %(onSecondaryContainer)s;
    box-shadow: inset 0 -2px %(primary)s;
}
scale trough highlight, progressbar progress {
    background-image: none;
    background-color: %(primary)s;
}
""" % colors
    if app.get("desktop") == "macos":
        append("zen-userchrome.css", """
.titlebar-buttonbox {
    --titlebar-button-size: 14px !important;
    --titlebar-button-spacing: 4px !important;
}
.titlebar-close { --atlas-light: #ff605c; }
.titlebar-min { --atlas-light: #ffbd44; }
.titlebar-max, .titlebar-restore { --atlas-light: #28c840; }
.titlebar-buttonbox :is(.titlebar-close, .titlebar-min, .titlebar-max, .titlebar-restore) > .toolbarbutton-icon {
    background-color: var(--atlas-light) !important;
    background-size: 10px !important;
    border-radius: 50% !important;
    box-shadow: inset 0 0 0 1px rgb(0 0 0 / 10%) !important;
    color: #202124 !important;
}
.titlebar-buttonbox:not(:hover, :focus-within) :is(.titlebar-close, .titlebar-min, .titlebar-max, .titlebar-restore) > .toolbarbutton-icon {
    background-image: none !important;
}
""")
        controls += """
headerbar {
    background-image: none;
    background-color: %(surfaceContainerLow)s;
    box-shadow: inset 0 -1px alpha(%(onSurface)s, 0.10);
}
.navigation-sidebar, placessidebar, .sidebar {
    background-color: %(surfaceContainerHigh)s;
}
.navigation-sidebar row, placessidebar row, entry, headerbar button {
    border-radius: 9px;
}
headerbar button.titlebutton, windowcontrols button {
    padding: 0;
    margin: 0 4px;
    min-width: 14px;
    min-height: 14px;
    border: none;
    border-radius: 100%%;
    background-color: transparent;
    box-shadow: none;
}
headerbar button.titlebutton.close, windowcontrols button.close {
    background-image: radial-gradient(circle, #ff605c 6px, shade(#ff605c, 0.92) 6.5px, transparent 7px);
}
headerbar button.titlebutton.minimize, windowcontrols button.minimize {
    background-image: radial-gradient(circle, #ffbd44 6px, shade(#ffbd44, 0.92) 6.5px, transparent 7px);
}
headerbar button.titlebutton.maximize, windowcontrols button.maximize {
    background-image: radial-gradient(circle, #28c840 6px, shade(#28c840, 0.92) 6.5px, transparent 7px);
}
headerbar button.titlebutton image, windowcontrols button image {
    background: none;
    box-shadow: none;
    opacity: 0;
    padding: 0;
    margin: 0;
    min-width: 14px;
    min-height: 14px;
}
headerbar button.titlebutton:hover image, windowcontrols:hover button image {
    opacity: 0.8;
    color: #202124;
}
""" % colors
    if app.get("desktop") in ("home-computer", "paper"):
        controls += """
button, entry, popover > contents, headerbar, menu, tooltip, notebook > header tab, scale slider {
    border-radius: 0;
}
"""
        if app["desktop"] == "home-computer":
            controls += """
button:not(.flat), entry, headerbar, popover > contents {
    border: 1px solid %(outline)s;
    box-shadow: inset 1px 1px %(surfaceBright)s, inset -1px -1px %(surfaceDim)s;
}
button:not(.flat):not(.suggested-action):not(.destructive-action) {
    background-image: none;
    background-color: %(surfaceContainerHigh)s;
    color: %(onSurface)s;
}
button:not(.flat):not(.suggested-action):not(.destructive-action):hover,
button:not(.flat):not(.suggested-action):not(.destructive-action):checked {
    background-color: %(secondaryContainer)s;
    color: %(onSecondaryContainer)s;
}
button:not(.flat):active, button:not(.flat):checked {
    box-shadow: inset 1px 1px %(surfaceDim)s, inset -1px -1px %(surfaceBright)s;
}
""" % colors
    for target in ("gtk-3.0-colors.css", "gtk-4.0-colors.css"):
        append(target, controls)
    if app.get("style") != "pixel":
        (out / "vscodium.json").write_text(json.dumps(codium, indent=2) + "\n")
        return
    quest_widgets.render(out, colors)
    controls = """
button, entry, popover, headerbar, menu, tooltip { border-radius: 0; }
button { border: 1px solid %(outline)s; box-shadow: inset 1px 1px %(surfaceBright)s, inset -1px -1px %(surfaceDim)s; }
""" % colors
    append("gtk-3.0-colors.css", controls)
    append("gtk-4.0-colors.css", controls + "button:focus-visible { outline: 2px solid %(primary)s; }" % colors)
    append("thunar.css", "treeview.view:selected, iconview.view:selected { border-radius: 0; }")
    append("zen-userchrome.css", """
#navigator-toolbox { border-bottom: 2px solid %(primary)s !important; }
#urlbar-background, .tab-background, toolbarbutton > .toolbarbutton-icon { border-radius: 0 !important; }
""" % colors)
    append("kitty.conf", "tab_bar_style separator\ntab_separator  ┃ \nactive_tab_font_style bold")
    append("zellij.kdl", "ui {\n    pane_frames {\n        rounded_corners false\n        hide_session_name false\n    }\n}")
    codium["workbench.productIconTheme"] = "atlas-pixel"
    codium["workbench.colorCustomizations"].update({"tab.activeBorderTop": colors["tertiary"],
        "sideBar.border": colors["primary"], "panel.border": colors["primary"]})
    (out / "vscodium.json").write_text(json.dumps(codium, indent=2) + "\n")


if __name__ == "__main__":
    if sys.argv[1] == "stage":
        stage(Path(sys.argv[2]))
    elif sys.argv[1] == "stage-selection":
        stage_selection(Path(sys.argv[2]))
    elif sys.argv[1] == "stage-editor-fonts":
        out = Path(sys.argv[2])
        codium = editor_fonts(STATE / "vscodium.json", read(out / "appearance.json", {}))
        (out / "vscodium.json").write_text(json.dumps(codium, indent=2) + "\n")
    elif sys.argv[1] == "shell-catalog":
        app = read(STATE / "appearance.json", {})
        prefs = read(HOME / ".local/state/quickshell/prefs.json", {})
        print(json.dumps({"desktops": list(manifests().values()),
                          "legacyDesktop": legacy_desktop(app.get("style"), prefs)}))
    elif sys.argv[1] == "catalog":
        print(json.dumps(list(manifests().values())))
    elif sys.argv[1] == "status":
        current = selection()
        app = read(STATE / "appearance.json", {})
        if app.get("desktop") == "pixel-quest":
            spec = manifests()["pixel-quest"]
            original = WALLS / spec["palette"] / spec["wallpaper"]
            matches = current["palette"] == spec["palette"] and Path(current["wallpaper"]).resolve() == original.resolve()
            print("Pixel Quest" if matches else "Customized")
        else:
            print(app.get("manifest", {}).get("name", current["style"].title()))
    else:
        try:
            print(json.dumps(plan(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else "")))
        except (ValueError, OSError) as error:
            sys.exit(f"Appearance: {error}")
