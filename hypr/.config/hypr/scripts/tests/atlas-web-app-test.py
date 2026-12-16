#!/usr/bin/env python3
"""Offline checks for the Apps menu registry."""

import os
from pathlib import Path
import runpy
import tempfile
import unittest
from unittest.mock import patch

SCRIPT = Path(__file__).resolve().parents[1] / "atlas-web-app"


class WebApps(unittest.TestCase):
    def setUp(self):
        data = self.enterContext(tempfile.TemporaryDirectory())
        self.enterContext(patch.dict(os.environ, XDG_DATA_HOME=data))
        self.app = runpy.run_path(str(SCRIPT))

    def test_persistence(self):
        url = "example.com/search?q=one&sort=two#results"
        name = "  Sam's $(test)  "
        key = self.app["add"](name, url)
        self.assertRegex(key, r"^[a-f0-9]{32}$")
        self.app["add"]("Second", "http://localhost:8188")
        saved = runpy.run_path(str(SCRIPT))["read_apps"]()
        self.assertEqual(len(saved), 2)
        self.assertEqual(saved[key], {"name": name.strip(), "url": "https://" + url})
        self.assertEqual(self.app["REGISTRY"].stat().st_mode & 0o077, 0)

    def test_names(self):
        self.app["add"]("Example", "example.com")
        for name in ("", " ", "All apps", "back", "Custom app", " YouTube", "EXAMPLE", "a\nb"):
            with self.subTest(name=name), self.assertRaises(ValueError):
                self.app["add"](name, "example.com")
        self.assertEqual(len(self.app["read_apps"]()), 1)

    def test_invalid_urls(self):
        for url in ("", "file:///tmp", "javascript:alert(1)", "ftp://example.com", "https://",
                    "bad url", "https://a:b@example.com", "https://example.com:99999", "bad..com"):
            with self.subTest(url=url), self.assertRaises(ValueError):
                self.app["add"]("Test", url)
        self.assertFalse(self.app["REGISTRY"].exists())

    def test_preserve_broken_registry(self):
        self.app["DATA"].mkdir()
        self.app["REGISTRY"].write_text("{")
        with self.assertRaises(ValueError):
            self.app["add"]("Example", "example.com")
        self.assertEqual(self.app["REGISTRY"].read_text(), "{")


if __name__ == "__main__":
    unittest.main()
