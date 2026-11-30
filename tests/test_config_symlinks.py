import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


REPO = Path(__file__).resolve().parents[1]
SCRIPT = REPO / "create_config_symlinks.py"


class OpenCodeLinksTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.config = Path(self.temp.name) / "config"
        self.target = self.config / "opencode"

    def run_linker(self, *args):
        return subprocess.run(
            [sys.executable, str(SCRIPT), "--config-dir", str(self.config), *args],
            capture_output=True, text=True, check=False,
        )

    def test_explicit_setup_preserves_private_state_and_backs_up_conflicts(self):
        self.target.mkdir(parents=True)
        (self.target / "opencode.jsonc").write_text("old settings\n")
        (self.target / "opencode.jsonc.backup").write_text("earlier backup\n")
        (self.target / "service.json").write_text("private service state\n")

        preview = self.run_linker("opencode", "--dry-run")
        self.assertEqual(preview.returncode, 0, preview.stdout + preview.stderr)
        self.assertFalse((self.target / "opencode.jsonc").is_symlink())
        self.assertFalse((self.target / "opencode.jsonc.backup-1").exists())

        result = self.run_linker("opencode")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual((self.target / "opencode.jsonc.backup-1").read_text(), "old settings\n")
        self.assertEqual((self.target / "service.json").read_text(), "private service state\n")
        for name in ("opencode.jsonc", "cli.json", "AGENTS.md", "plugins", "skills", "agents", "commands", "dream.py", "memory.md"):
            self.assertEqual((self.target / name).resolve(), (REPO / "opencode" / name).resolve())
        self.assertEqual(self.run_linker("opencode").returncode, 0)
        self.assertFalse((self.target / "opencode.jsonc.backup-2").exists())

    def test_all_excludes_opencode(self):
        self.assertEqual(self.run_linker("--all").returncode, 0)
        self.assertFalse(self.target.exists())

    def test_symlinked_opencode_directory_is_rejected(self):
        self.config.mkdir()
        self.target.symlink_to(REPO / "opencode", target_is_directory=True)
        self.assertNotEqual(self.run_linker("opencode").returncode, 0)

    def test_checkout_cannot_be_used_as_target(self):
        result = subprocess.run(
            [sys.executable, str(SCRIPT), "--config-dir", str(REPO), "opencode", "--dry-run"],
            capture_output=True, text=True, check=False,
        )
        self.assertNotEqual(result.returncode, 0)

    @unittest.skipUnless(shutil.which("opencode"), "OpenCode is not installed")
    def test_opencode_loads_both_configs(self):
        self.target.mkdir(parents=True)
        shared = Path(self.temp.name) / "shared.jsonc"
        shared.write_text('{"model":"test/shared-model"}\n')
        (self.target / "opencode.jsonc").symlink_to(shared)
        private = self.target / "opencode.json"
        private.write_text('{}\n')
        home = Path(self.temp.name)
        env = {
            "PATH": os.environ["PATH"], "HOME": str(home),
            "XDG_CONFIG_HOME": str(self.config), "XDG_DATA_HOME": str(home / "data"),
            "XDG_CACHE_HOME": str(home / "cache"), "XDG_STATE_HOME": str(home / "state"),
            "TMPDIR": str(home),
        }
        result = subprocess.run(
            [shutil.which("opencode"), "debug", "config", "--standalone"],
            cwd=home, env=env, capture_output=True, text=True, timeout=60,
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        paths = {entry.get("path") for entry in json.loads(result.stdout)}
        self.assertIn(str(private), paths)
        self.assertIn(str(self.target / "opencode.jsonc"), paths)


if __name__ == "__main__":
    unittest.main()
