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
    assert prefs["menuTheme"] == "atlas-Meridian"
    prefs.update(menuTheme="atlas-Relay", soundVolume=0.27)
    prefs["menuThemeColors"]["other"] = {"unrelated": "red"}
    settings.write_text(json.dumps(prefs))
    menu["root"]["children"][0]["name"] = "Custom"
    menus.write_text(json.dumps(original))
    saved = menus.read_bytes()
    subprocess.run([command, "setup"], env=env, check=True)
    assert menus.read_bytes() == saved

    (state / "appearance.json").write_text("{}")
    (state / "motion.json").write_text('{"motion_enabled":false}')
    (state / "ui-font").write_text("Test Sans")
    palette = json.loads((home / ".local/share/atlas-kando/fallback.json").read_text())
    palette["primary"] = "#3487aa"
    (state / "palette.json").write_text(json.dumps(palette))
    changes = home / "changes"
    changes.write_text(str(state / "palette.json") + "\n")
    lib = REPO / "theme-engine/.config/theme-engine/lib"
    subprocess.run(["bash", "-ec", 'source "$1/reload.sh"; STATE_DIR=$2; theme_engine_reload "$3"',
                    "test", lib, state, changes], env=env, check=True)
    prefs = json.loads(settings.read_text())
    assert prefs["menuTheme"] == "atlas-Relay" and prefs["soundVolume"] == 0.27
    assert not prefs["enableMenuAnimations"] and prefs["fadeInDuration"] == 0
    assert prefs["menuThemeColors"]["other"] == {"unrelated": "red"}
    for slug in ("atlas-Meridian", "atlas-Raft", "atlas-Relay"):
        theme = config / "menu-themes" / slug
        assert (theme / "preview.jpg").stat().st_size
        assert "Test Sans" in (theme / "theme.css").read_text()
        colors = json.loads((theme / "theme.json5").read_text())["colors"]
        assert colors["atlas-accent"] == palette["primary"]
        assert colors == prefs["menuThemeColors"][slug] == prefs["darkMenuThemeColors"][slug]
    modified = settings.stat().st_mtime_ns
    subprocess.run([command, "sync"], env=env, check=True)
    assert settings.stat().st_mtime_ns == modified and menus.read_bytes() == saved
    print("Kando setup, action routes, palette reload, reduced motion and editable settings passed.")
