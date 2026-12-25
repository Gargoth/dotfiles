#!/usr/bin/env python3
"""Exercise OpenCode profile switching in disposable homes."""

import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

FUNCTIONS = Path(__file__).resolve().parents[1] / "functions"
FISH = shutil.which("fish") or "fish"


class OcprofileTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name) / "home"
        self.config_home = self.home / ".config"
        self.opencode_dir = self.config_home / "opencode"
        self.profiles = self.opencode_dir / "profiles"
        self.profiles.mkdir(parents=True)
        for name in ("personal", "work-copilot"):
            (self.profiles / f"{name}.json").write_text("{}\n")
        self.config = self.opencode_dir / "opencode.json"
        self.env = {
            "HOME": str(self.home),
            "PATH": "/usr/bin:/bin",
            "XDG_CONFIG_HOME": str(self.config_home),
        }

    def ocprofile(self, *args):
        script = 'source "$argv[1]"; ocprofile $argv[2..]'
        return subprocess.run(
            [FISH, "--no-config", "-c", script, str(FUNCTIONS / "ocprofile.fish"), *args],
            env=self.env,
            text=True,
            capture_output=True,
            check=False,
        )

    def test_switches_active_profile_symlink(self):
        result = self.ocprofile("personal")
        self.assertEqual(result.returncode, 0, result.stderr)

        result = self.ocprofile("work-copilot")

        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue(self.config.is_symlink())
        self.assertEqual(os.readlink(self.config), "profiles/work-copilot.json")

    def test_rejects_unknown_profile_without_changing_active_profile(self):
        result = self.ocprofile("personal")
        self.assertEqual(result.returncode, 0, result.stderr)

        result = self.ocprofile("missing")

        self.assertEqual(result.returncode, 2)
        self.assertEqual(os.readlink(self.config), "profiles/personal.json")

    def test_fails_when_profiles_are_missing(self):
        shutil.rmtree(self.profiles)

        result = self.ocprofile("personal")

        self.assertEqual(result.returncode, 1)
        self.assertFalse(self.config.exists() or self.config.is_symlink())


if __name__ == "__main__":
    unittest.main()
