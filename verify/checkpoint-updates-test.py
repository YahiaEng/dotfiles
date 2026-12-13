#!/usr/bin/env python3
"""Verify package checkpoint grouping and backups on a disposable root."""

import contextlib
from io import StringIO
from pathlib import Path
import runpy
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch


HELPER = runpy.run_path(str(Path(__file__).resolve().parents[1] / "system/usr/local/bin/arch-checkpoint"))
STATE = HELPER["create"].__globals__


class PackageCheckpoints(unittest.TestCase):
    def setUp(self):
        self.fixture = Path(self.enterContext(TemporaryDirectory(prefix="atlas-checkpoint-test-")))
        self.root = self.fixture / "root"
        self.image = self.root / "etc/fstab"
        for name in ("etc/fstab", "usr/bin/pacman", "var/lib/pacman/local/ALPM_DB_VERSION"):
            file = self.root / name
            file.parent.mkdir(parents=True, exist_ok=True)
            file.write_text("Before the full update.\n")
        self.store = self.root / ".arch-checkpoints"
        self.store.mkdir()
        self.mounts = {".": ["ext4", "test-uuid", "/"]}
        self.enterContext(patch.dict(STATE, {"layout": lambda *_: (self.mounts, [])}))
        self.enterContext(patch("os.sync"))

    def capture(self, update=None, kind="packages"):
        with patch.dict(STATE, {"package_update": lambda: update}), contextlib.redirect_stdout(StringIO()) as output:
            HELPER["create"](self.root, self.store, kind)
        return output.getvalue().strip()

    def test_one_backup_per_run_and_separate_transactions_remain_protected(self):
        first = self.capture("boot:100:30")
        self.image.write_text("After repository update.\n")
        standalone = self.capture()
        self.image.write_text("After a standalone transaction.\n")
        self.assertEqual(self.capture("boot:100:30"), f"Reusing checkpoint {first} for this Paru update.")
        self.assertEqual(len(HELPER["entries"](self.store)), 2)
        self.assertEqual((self.store / first / "tree/etc/fstab").read_text(), "Before the full update.\n")
        self.assertEqual((self.store / standalone / "tree/etc/fstab").read_text(), "After repository update.\n")

        following = self.capture("boot:100:90")
        self.assertEqual(len(HELPER["entries"](self.store)), 3)
        self.assertNotEqual(first, following)

    def test_invalid_backup_or_changed_mount_layout_creates_replacement(self):
        first = self.capture("boot:100:30")
        (self.store / first / "tree/etc/fstab").unlink()
        replacement = self.capture("boot:100:30")
        self.assertNotEqual(first, replacement)
        self.mounts["boot"] = ["vfat", "test-esp", "/"]
        after_mount = self.capture("boot:100:30")
        self.assertNotEqual(replacement, after_mount)

    def test_manual_checkpoint_is_independent(self):
        self.capture("boot:100:30")
        self.assertTrue(self.capture("boot:100:30", kind="manual").endswith("-manual"))
        self.assertEqual(len(HELPER["entries"](self.store)), 2)

    def test_batch_identity_comes_from_full_upgrade_ancestor(self):
        proc = self.fixture / "proc"

        def process(pid, parent, executable, *args):
            directory = proc / str(pid)
            directory.mkdir(parents=True)
            tail = " ".join(["S", str(parent), *(["0"] * 17), "30", "0"])
            (directory / "stat").write_text(f"{pid} (process name) {tail}")
            (directory / "exe").symlink_to(executable)
            (directory / "cmdline").write_bytes(b"\0".join(arg.encode() for arg in (executable, *args)) + b"\0")

        boot = proc / "sys/kernel/random/boot_id"
        boot.parent.mkdir(parents=True)
        boot.write_text("boot\n")
        process(200, 150, "/usr/bin/pacman", "--upgrade")
        process(150, 100, "/usr/bin/sudo")
        process(100, 1, "/usr/bin/paru (deleted)", "-Syu")
        with patch.dict(STATE, {"PROC": proc}), patch("os.getppid", return_value=200):
            self.assertEqual(HELPER["package_update"](), "boot:100:30")
            (proc / "100/cmdline").write_bytes(b"paru\0-S\0extra-package\0")
            self.assertIsNone(HELPER["package_update"]())


if __name__ == "__main__":
    unittest.main()
