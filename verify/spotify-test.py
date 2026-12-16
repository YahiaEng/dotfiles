#!/usr/bin/env python3
"""Exercise the actual Spicetify CLI on disposable Spotify package inputs."""

import os
from pathlib import Path
import runpy
import shutil
import subprocess
import tempfile
from unittest.mock import patch

REPO = Path(__file__).resolve().parents[1]

with tempfile.TemporaryDirectory(prefix="atlas-spotify-") as directory:
    home = Path(directory)
    (home / ".local").mkdir()
    env = dict(HOME=directory, XDG_CONFIG_HOME=str(home / ".config"),
               XDG_CACHE_HOME=str(home / ".cache"), PATH="/usr/bin")
    subprocess.run(["stow", "--target", home, "spotify"], cwd=REPO, env=env, check=True)
    entry = home / ".local/share/applications/spotify.desktop"
    subprocess.run(["desktop-file-validate", entry], check=True)
    with patch.dict(os.environ, env, clear=True):
        launcher = runpy.run_path(str(home / ".local/bin/spotify"))
        source = home / "package"
        (source / "Apps").mkdir(parents=True)
        for item in (Path("/opt/spotify/spotify"), *Path("/opt/spotify/Apps").glob("*.spa")):
            shutil.copy2(item, source / item.relative_to("/opt/spotify"))
        prepare = launcher["prepare"]
        with patch.dict(prepare.__globals__, SOURCE=source):
            first = prepare()
            stamp = first.stat().st_ctime_ns
            assert prepare().stat().st_ctime_ns == stamp
            assert not (home / ".config/spotify/prefs").exists()
            assert not (home / ".config/spicetify").exists()
            assert not (home / ".local/state/spicetify").exists()
            # Model a package replacement with identical size and timestamp.
            archive = source / "Apps/xpui.spa"
            replacement = home / "new.spa"
            shutil.copy2(archive, replacement)
            replacement.replace(archive)
            second = prepare()
            assert second != first and not first.exists()
            assert archive.is_file() and not (source / "Apps/xpui").exists()
            xpui = second.parent / "Apps/xpui"
            assert b"Atlas Glass" in (xpui / "user.css").read_bytes()
            assert "#121820" in (xpui / "colors.css").read_text()
            assert not list(home.glob("AGENTS.md"))
            with patch.dict(prepare.__globals__, CLI=Path("/usr/bin/false")), \
                    patch.object(os, "execv") as execute, patch("sys.argv", ["spotify", "--uri=spotify:test"]):
                launcher["main"]()
                execute.assert_called_once_with("/usr/bin/spotify", ["/usr/bin/spotify", "--uri=spotify:test"])
            assert prepare() == second
            assert (xpui / "user.css").is_file()

print("Spotify fresh profile, cache reuse, package replacement and fallback passed")
