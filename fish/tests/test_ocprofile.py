#!/usr/bin/env python3
"""Exercise OpenCode profile switching in disposable homes."""

import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

FISH_DIR = Path(__file__).resolve().parents[1]
FUNCTIONS = FISH_DIR / "functions"
COMPLETION = FISH_DIR / "completions" / "ocprofile.fish"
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
        script = 'source "$argv[1]"; source "$argv[2]"; ocprofile $argv[3..]'
        return subprocess.run(
            [
                FISH,
                "--no-config",
                "-c",
                script,
                str(FUNCTIONS / "_dotfiles_opencode_profiles.fish"),
                str(FUNCTIONS / "ocprofile.fish"),
                *args,
            ],
            env=self.env,
            text=True,
            capture_output=True,
            check=False,
        )

    def complete(self, commandline):
        script = 'source "$argv[1]"; source "$argv[2]"; complete -C "$argv[3]"'
        return subprocess.run(
            [
                FISH,
                "--no-config",
                "-c",
                script,
                str(FUNCTIONS / "_dotfiles_opencode_profiles.fish"),
                str(COMPLETION),
                commandline,
            ],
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

    def test_completes_profile_names_for_the_first_argument(self):
        result = self.complete("ocprofile ")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.splitlines(), ["personal", "work-copilot"])

        result = self.complete("ocprofile work-")
        self.assertEqual(result.stdout.splitlines(), ["work-copilot"])

        result = self.complete("ocprofile personal ")
        self.assertEqual(result.stdout.splitlines(), [])

    def test_selects_profile_with_gum_and_keeps_existing_on_cancel(self):
        result = self.ocprofile("personal")
        self.assertEqual(result.returncode, 0, result.stderr)
        bin_dir = Path(self.tmp.name) / "bin"
        bin_dir.mkdir()
        gum = bin_dir / "gum"
        self.env["PATH"] = f"{bin_dir}:/usr/bin:/bin"

        gum.write_text("#!/bin/sh\ncat >/dev/null\nexit 1\n")
        gum.chmod(0o755)
        result = self.ocprofile()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(os.readlink(self.config), "profiles/personal.json")

        gum.write_text("#!/bin/sh\ncat >/dev/null\nprintf 'work-copilot\\n'\n")
        gum.chmod(0o755)
        result = self.ocprofile()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(os.readlink(self.config), "profiles/work-copilot.json")


if __name__ == "__main__":
    unittest.main()
