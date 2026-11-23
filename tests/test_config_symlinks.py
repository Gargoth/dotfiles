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
        private = self.target / "opencode.json"
        private.write_text('{"mcp": {"servers": {}}}\n')
        private.chmod(0o600)
        (self.target / "opencode.jsonc").write_text("old settings\n")
        (self.target / "opencode.jsonc.backup").write_text("earlier backup\n")
        (self.target / "service.json").write_text("private service state\n")

        preview = self.run_linker("opencode", "--dry-run")
        self.assertEqual(preview.returncode, 0, preview.stdout + preview.stderr)
        self.assertFalse((self.target / "opencode.jsonc").is_symlink())
        self.assertFalse((self.target / "opencode.jsonc.backup-1").exists())

        result = self.run_linker("opencode")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(private.read_text(), '{"mcp": {"servers": {}}}\n')
        self.assertEqual((self.target / "opencode.jsonc.backup-1").read_text(), "old settings\n")
        self.assertEqual((self.target / "service.json").read_text(), "private service state\n")
        for name in ("opencode.jsonc", "cli.json", "AGENTS.md", "plugins", "skills"):
            self.assertEqual((self.target / name).resolve(), (REPO / "opencode" / name).resolve())
        self.assertEqual(self.run_linker("opencode").returncode, 0)
        self.assertFalse((self.target / "opencode.jsonc.backup-2").exists())

    def test_fresh_setup_creates_private_config_before_linking(self):
        self.assertEqual(self.run_linker("opencode", "--dry-run").returncode, 0)
        self.assertFalse(self.config.exists())
        result = self.run_linker("opencode")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        private = self.target / "opencode.json"
        self.assertEqual(json.loads(private.read_text()), {})
        self.assertFalse(private.is_symlink())
        self.assertEqual(private.stat().st_mode & 0o777, 0o600)
        self.assertNotIn("mcp", json.loads((self.target / "opencode.jsonc").read_text()))

    def test_all_excludes_opencode_and_symlinked_private_paths_are_rejected(self):
        self.assertEqual(self.run_linker("--all").returncode, 0)
        self.assertFalse(self.target.exists())
        self.target.mkdir()
        outside = Path(self.temp.name) / "private"
        outside.write_text("untouched")
        (self.target / "opencode.json").symlink_to(outside)
        self.assertNotEqual(self.run_linker("opencode").returncode, 0)
        self.assertEqual(outside.read_text(), "untouched")
        self.assertFalse((self.target / "opencode.jsonc").exists())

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

    def test_insecure_private_file_is_rejected_without_changes(self):
        self.target.mkdir(parents=True)
        private = self.target / "opencode.json"
        private.write_text("private")
        private.chmod(0o644)
        self.assertNotEqual(self.run_linker("opencode").returncode, 0)
        self.assertEqual(private.read_text(), "private")
        self.assertFalse((self.target / "opencode.jsonc").exists())

    @unittest.skipUnless(shutil.which("opencode"), "OpenCode is not installed")
    def test_opencode_loads_both_configs_and_writes_mcp_to_private_file(self):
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
            [shutil.which("opencode"), "mcp", "add", "probe", "--global", "--url", "https://example.invalid/mcp"],
            cwd=home, env=env, capture_output=True, text=True, timeout=30,
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("probe", json.loads(private.read_text())["mcp"]["servers"])
        self.assertEqual(json.loads(shared.read_text()), {"model": "test/shared-model"})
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
