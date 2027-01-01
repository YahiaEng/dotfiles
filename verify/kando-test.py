#!/usr/bin/env python3
"""Exercise the actual Atlas adapter and post-publication hook in an isolated home."""
import json
from pathlib import Path
import subprocess
import tempfile

REPO = Path(__file__).resolve().parents[1]


def verify_actions(node):
    if node["type"] == "button":
        close, execute = node["selectWorkflow"]["actions"]
        assert close["type"] == "close-menu" and execute["type"] == "execute-command"
        return [execute["command"]]
    keys = [(child.get("selectWorkflow") or child["openWorkflow"])["quickSelectKey"]
            for child in node["children"]]
    assert len(set(keys)) == len(keys)
    return [cmd for child in node["children"] for cmd in verify_actions(child)]


with tempfile.TemporaryDirectory() as temp:
    home = Path(temp)
    state = home / ".local/state/theme"
    state.mkdir(parents=True)
    env = {"HOME": temp, "PATH": "/usr/bin", "WAYLAND_DISPLAY": "atlas-test"}
    subprocess.run(["stow", "--dir", REPO, "--target", home, "--no-folding", "kando"],
                   env=env, check=True)
    command = home / ".local/bin/atlas-kando"
    config = home / ".config/kando"
    menus = config / "menus.json"
    settings = config / "config.json"
    subprocess.run([command, "sync"], env=env, check=True)
    assert not config.exists()
    subprocess.run([command, "setup"], env=env, check=True)
    original = json.loads(menus.read_text())
    menu, = original["menus"]
    assert menu["shortcutID"] == "atlas"
    assert [child["angle"] for child in menu["root"]["children"]] == list(range(0, 360, 45))
    actions = verify_actions(menu["root"])
    assert len(actions) == 20
    assert "atlas-terminal" in actions and "qs ipc call launcher open theme" in actions
    assert any("dev.noctalia.luciole.desktop" in cmd for cmd in actions)
    assert any("codium.desktop" in cmd for cmd in actions)
    prefs = json.loads(settings.read_text())
    assert prefs["menuTheme"] == "atlas-Parallax"
    themes = ("Parallax", "Fleur", "Switchboard")
    legacy = ("atlas-Meridian", "atlas-Raft", "atlas-Relay")
    for slug in legacy:
        directory = config / "menu-themes" / slug
        directory.mkdir()
        (directory / "theme.json5").write_text('{"author":"Atlas","license":"LicenseRef-Atlas"}')
        (directory / "theme.css").write_text("custom edit")
        for key in ("menuThemeColors", "darkMenuThemeColors"):
            prefs[key][slug] = {}
    prefs.update(menuTheme="atlas-Relay", darkMenuTheme="atlas-Raft", soundVolume=0.27)
    prefs["menuThemeColors"]["other"] = {"unrelated": "red"}
    settings.write_text(json.dumps(prefs))
    menu["root"]["children"][0]["name"] = "Custom"
    menus.write_text(json.dumps(original))
    saved = menus.read_bytes()
    subprocess.run([command, "setup"], env=env, check=True)
    assert menus.read_bytes() == saved
    migrated = json.loads(settings.read_text())
    assert migrated["menuTheme"] == "atlas-Switchboard" and migrated["darkMenuTheme"] == "atlas-Fleur"
    assert sorted(p.name for p in (config / "menu-themes").iterdir()) == sorted("atlas-" + n for n in themes)
    for slug in legacy:
        assert (config / ".atlas-retired" / slug / "theme.css").read_text() == "custom edit"
        assert slug not in migrated["menuThemeColors"] and slug not in migrated["darkMenuThemeColors"]
    for name in themes:
        subprocess.run([command, "set-theme", name], env=env, check=True)
        assert json.loads(settings.read_text())["menuTheme"] == "atlas-" + name
    assert subprocess.run([command, "set-theme", "invalid"], env=env, stderr=subprocess.PIPE).returncode

    (state / "appearance.json").write_text("{}")
    (state / "motion.json").write_text('{"motion_enabled":false}')
    (state / "ui-font").write_text("Test Sans")
    (state / "mono-font").write_text("Test Mono")
    palette = json.loads((home / ".local/share/atlas-kando/fallback.json").read_text())
    palette["primary"] = "#3487aa"
    (state / "palette.json").write_text(json.dumps(palette))
    changes = home / "changes"
    changes.write_text(str(state / "palette.json") + "\n")
    lib = REPO / "theme-engine/.config/theme-engine/lib"
    subprocess.run(["bash", "-ec", 'source "$1/reload.sh"; STATE_DIR=$2; theme_engine_reload "$3"',
                    "test", lib, state, changes], env=env, check=True)
    prefs = json.loads(settings.read_text())
    assert prefs["menuTheme"] == "atlas-Switchboard" and prefs["soundVolume"] == 0.27
    assert not prefs["enableMenuAnimations"] and prefs["fadeInDuration"] == 0
    assert prefs["menuThemeColors"]["other"] == {"unrelated": "red"}
    for name in themes:
        slug = "atlas-" + name
        theme = config / "menu-themes" / slug
        assert (theme / "preview.jpg").stat().st_size
        css = (theme / "theme.css").read_text()
        assert "Test Sans" in css and "@keyframes" in css and "@media all" in css
        assert "Test Mono" in css or name == "Fleur"
        description = json.loads((theme / "theme.json5").read_text())
        assert [layer["class"] for layer in description["layers"]] == ["mark", "title", "face", "rim", "needle", "halo"]
        colors = description["colors"]
        assert colors["atlas-accent"] == palette["primary"]
        assert colors["atlas-second"] == palette["secondary"] and colors["atlas-third"] == palette["tertiary"]
        assert colors == prefs["menuThemeColors"][slug] == prefs["darkMenuThemeColors"][slug]
    modified = settings.stat().st_mtime_ns
    subprocess.run([command, "sync"], env=env, check=True)
    assert settings.stat().st_mtime_ns == modified and menus.read_bytes() == saved
    prefs.update(menuTheme="custom", enableDarkModeForMenuThemes=True)
    settings.write_text(json.dumps(prefs))
    subprocess.run([command, "sync"], env=env, check=True)
    assert json.loads(settings.read_text())["menuTheme"] == "custom"
    subprocess.run([command, "set-theme", "Fleur"], env=env, check=True)
    prefs = json.loads(settings.read_text())
    assert prefs["menuTheme"] == prefs["darkMenuTheme"] == "atlas-Fleur"
    assert menus.read_bytes() == saved
    print("Kando migration, theme selection, actions, palette reload, motion and local edits passed.")
