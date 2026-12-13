#!/usr/bin/env python3
"""Exercise the SDDM chooser and publisher without changing the host greeter."""

import contextlib
import io
import json
import os
from pathlib import Path
import runpy
import subprocess
import tarfile
from tempfile import TemporaryDirectory
from types import SimpleNamespace
import unittest
from unittest.mock import patch


REPO = Path(__file__).resolve().parents[1]
HELPER = runpy.run_path(str(REPO / "system/install-atlas-greeter"))
STATE = HELPER["apply"].__globals__


def local_admin(*args, capture=False):
    return subprocess.run(args, text=True, capture_output=capture, check=True).stdout


def fixture_theme(value, stage):
    theme = stage / value
    (theme / "font").mkdir(parents=True)
    for name in ("metadata.desktop", "Main.qml", "theme.conf", "LICENSE", "bg.mp4", "font/display.ttf"):
        (theme / name).write_text(name)
    return theme


class LoginThemeTest(unittest.TestCase):
    def setUp(self):
        self.root = Path(self.enterContext(TemporaryDirectory(prefix="atlas-sddm-test-")))
        vendor = self.root / "vendor"
        vendor.mkdir()
        self.config = self.root / "config"
        self.config.mkdir()
        self.main = self.root / "sddm.conf"
        self.themes = self.root / "themes"
        self.selection = self.config / STATE["SELECTION"]
        self.vendor = vendor / "default.conf"
        self.vendor.write_text(f"[Theme]\nCurrent=maya\nThemeDir={self.themes}\n")
        self.enterContext(patch.dict(STATE, {
            "VENDOR_CONFIG": vendor, "CONFIG": self.config, "MAIN_CONFIG": self.main,
            "admin": local_admin, "stage_qylock": fixture_theme,
            "qylock_installed": lambda path: path.is_dir() and path.stat().st_uid == os.getuid(),
        }))
        self.enterContext(patch("shutil.which", return_value="/usr/bin/sddm-greeter-qt6"))
        self.enterContext(contextlib.redirect_stdout(io.StringIO()))

    @staticmethod
    def select(value):
        HELPER["apply"](SimpleNamespace(select=value, restore=False, install=False, appearance=False))

    def test_catalog_and_config_precedence(self):
        self.selection.write_text("[Theme]\nCurrent=atlas\n")
        self.main.write_text("[General]\nInputMethod=qtvirtualkeyboard\n[Theme]\nCurrent=personal\n")
        buffer = io.StringIO()
        with contextlib.redirect_stdout(buffer):
            HELPER["print_catalog"]()
        catalog = json.loads(buffer.getvalue())
        self.assertEqual(catalog["active"], "personal")
        self.assertEqual(len(catalog["options"]), 47)
        self.assertEqual(len({choice["value"] for choice in catalog["options"]}), 47)
        self.assertIn({"value": "pixel-coffee", "display": "Pixel · Coffee"}, catalog["options"])
        with self.assertRaisesRegex(RuntimeError, "overrides Atlas Settings"):
            self.select("pixel-coffee")
        self.assertEqual(self.selection.read_text(), "[Theme]\nCurrent=atlas\n")
        self.assertFalse(self.themes.exists())

    def test_assets_publish_before_selection_and_reselection_is_offline(self):
        self.select("pixel-coffee")
        self.assertEqual(HELPER["active_theme"](), "pixel-coffee")
        name = f"qylock-pixel-coffee-{HELPER['REVISION'][:12]}"
        self.assertEqual(self.selection.read_text(), f"[Theme]\nCurrent={name}\n")
        destination = self.themes / name
        self.assertEqual((destination / "bg.mp4").read_text(), "bg.mp4")
        self.assertEqual((destination / "font/display.ttf").read_text(), "font/display.ttf")
        self.assertEqual(destination.stat().st_mode & 0o777, 0o755)
        with patch.dict(STATE, {"stage_qylock": unittest.mock.Mock(side_effect=AssertionError("unexpected fetch"))}):
            self.select("pixel-coffee")
        self.select("system")
        self.assertFalse(self.selection.exists())
        self.assertEqual(HELPER["active_theme"](), "maya")
        self.assertTrue(destination.is_dir())

    def test_failed_asset_setup_keeps_preceding_theme(self):
        self.selection.write_text("[Theme]\nCurrent=atlas\n")
        with patch.dict(STATE, {"stage_qylock": unittest.mock.Mock(side_effect=RuntimeError("network unavailable"))}):
            with self.assertRaisesRegex(RuntimeError, "network unavailable"):
                self.select("pixel-coffee")
        self.assertEqual(HELPER["active_theme"](), "atlas")
        self.assertEqual(list(self.config.iterdir()), [self.selection])

    def test_failed_publication_cleans_staging(self):
        self.selection.write_text("[Theme]\nCurrent=atlas\n")

        def fail_copy(*args, **kwargs):
            if args[0] == "cp":
                raise RuntimeError("could not copy artwork")
            return local_admin(*args, **kwargs)

        with patch.dict(STATE, {"admin": fail_copy}):
            with self.assertRaisesRegex(RuntimeError, "could not copy artwork"):
                self.select("pixel-coffee")
        self.assertEqual(HELPER["active_theme"](), "atlas")
        self.assertEqual(list(self.themes.iterdir()), [])

    def test_graphical_switch_requests_single_authorization_after_staging(self):
        self.selection.write_text("[Theme]\nCurrent=atlas\n")
        calls = []
        messages = io.StringIO()

        def authorize(command, *, stdin):
            self.assertEqual(messages.getvalue().splitlines()[-1], "authorization-requested")
            calls.append(command)
            with tarfile.open(fileobj=stdin, mode="r|") as bundle:
                self.assertIn("./font/display.ttf", bundle.getnames())
            return SimpleNamespace(returncode=126)

        with patch.dict(STATE, {"graphical_available": lambda: True}), patch("subprocess.run", authorize), \
                contextlib.redirect_stdout(messages):
            self.assertEqual(HELPER["graphical"]("pixel-coffee"), 126)
        self.assertEqual(calls, [["pkexec", "--disable-internal-agent", HELPER["POLKIT_HELPER"],
                                 "--publish", "pixel-coffee", "--assets"]])
        self.assertEqual(HELPER["active_theme"](), "atlas")

    def test_graphical_publisher_rejects_link_assets(self):
        link = tarfile.TarInfo("avatar.png")
        link.type = tarfile.SYMTYPE
        link.linkname = "elsewhere.png"
        with self.assertRaises(tarfile.FilterError):
            HELPER["asset_filter"](link, self.root)


if __name__ == "__main__":
    unittest.main()
