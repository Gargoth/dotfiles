#!/usr/bin/env python3
"""Exercise Fish startup PATH ordering and deduplication in disposable homes."""

import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

CONF_D = Path(__file__).resolve().parents[1] / "conf.d"
DEFAULT_BIN = "/nix/var/nix/profiles/default/bin"
DAEMON = "/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish"
FISH = shutil.which("fish") or "fish"


class StartupTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name)
        self.daemon = self.home / "nix-daemon.fish"
        self.default_bin = self.home / "nix-default/bin"
        self.system_bin = self.home / "system/bin"
        self.system_bin.mkdir(parents=True)
        (self.home / "tmp").mkdir()
        conf_d = self.home / ".config/fish/conf.d"
        conf_d.mkdir(parents=True)
        for name in ("00-nix.fish", "integrations.fish"):
            contents = (
                (CONF_D / name)
                .read_text()
                .replace(DAEMON, f'"{self.daemon}"')
                .replace(DEFAULT_BIN, f'"{self.default_bin}"')
            )
            (conf_d / name).write_text(contents)
        (conf_d / "nix.fish").write_text(
            "set -gx TEST_SYSTEM_NIX yes\n"
            f'if test -z "$__ETC_PROFILE_NIX_SOURCED"; and test -r "{self.daemon}"\n'
            f'    source "{self.daemon}"\n'
            "end\n"
        )
        self.env = {
            "HOME": str(self.home),
            "PATH": f"{self.system_bin}:/usr/bin:/bin",
            "TERM": "dumb",
            "TMPDIR": str(self.home / "tmp"),
            "XDG_CONFIG_HOME": str(self.home / ".config"),
            "XDG_DATA_HOME": str(self.home / ".local/share"),
            "XDG_CACHE_HOME": str(self.home / ".cache"),
        }

    def install_mise(self, bin_dir, label):
        bin_dir.mkdir(parents=True, exist_ok=True)
        mise = bin_dir / "mise"
        mise.write_text(
            f'#!/bin/sh\n[ "$1 $2" = "activate fish" ] && echo "set -gx TEST_MISE {label}"\n'
        )
        mise.chmod(0o755)

    def startup(self, script=None):
        if script is None:
            script = (
                'printf "%s\\n" (string join : $PATH) "mise=$TEST_MISE" "system=$TEST_SYSTEM_NIX"'
            )
        result = subprocess.run(
            [FISH, "--login", "--interactive", "--command", script],
            env=self.env,
            cwd=self.home,
            text=True,
            capture_output=True,
            check=True,
        )
        return result.stdout.splitlines()

    def test_profile_precedence_and_dedup_before_mise(self):
        user_bin = self.home / ".nix-profile/bin"
        local_bin = self.home / ".local/bin"
        for directory, label in (
            (user_bin, "user"),
            (self.default_bin, "default"),
            (local_bin, "local"),
            (self.system_bin, "system"),
        ):
            self.install_mise(directory, label)
        self.env["PATH"] = f"{user_bin}:{self.default_bin}:{self.env['PATH']}"
        path, mise, system = self.startup()
        paths = path.split(":")
        self.assertEqual(paths.count(str(user_bin)), 1)
        self.assertEqual(paths.count(str(self.default_bin)), 1)
        self.assertLess(paths.index(str(user_bin)), paths.index(str(self.default_bin)))
        self.assertLess(paths.index(str(user_bin)), paths.index(str(local_bin)))
        self.assertLess(paths.index(str(user_bin)), paths.index(str(self.system_bin)))
        self.assertEqual(mise, "mise=user")
        self.assertEqual(system, "system=yes")

    def test_xdg_profile_beats_legacy_profile(self):
        self.install_mise(self.home / ".nix-profile/bin", "legacy")
        self.env["XDG_STATE_HOME"] = str(self.home / "state")
        self.install_mise(self.home / "state/nix/profile/bin", "xdg")
        _, mise, _ = self.startup()
        self.assertEqual(mise, "mise=xdg")

    def test_daemon_loads_once_before_mise(self):
        user_bin = self.home / ".nix-profile/bin"
        self.install_mise(user_bin, "user")
        (user_bin / "mise").write_text(
            '#!/bin/sh\n[ -n "$NIX_PROFILES" ] || exit 1\necho "set -gx TEST_MISE user"\n'
        )
        self.daemon.write_text(
            'echo loaded >> "$HOME/daemon-log"\n'
            "set -gx __ETC_PROFILE_NIX_SOURCED 1\n"
            "set -gx NIX_PROFILES fixture\n"
            'fish_add_path --global "$HOME/.nix-profile/bin"\n'
        )
        _, mise, system = self.startup()
        self.assertEqual(mise, "mise=user")
        self.assertEqual(system, "system=yes")
        self.assertEqual((self.home / "daemon-log").read_text().splitlines(), ["loaded"])


if __name__ == "__main__":
    unittest.main()
