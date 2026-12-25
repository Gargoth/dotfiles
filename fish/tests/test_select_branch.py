#!/usr/bin/env python3
"""Exercise branch picker plumbing against a stub gum binary."""

import subprocess
import tempfile
import unittest
from pathlib import Path

FUNCTIONS = Path(__file__).resolve().parents[1] / "functions"


class SelectBranchTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.bin_dir = Path(self.tmp.name) / "bin"
        self.bin_dir.mkdir()
        self.args_log = Path(self.tmp.name) / "args"
        self.gum = self.bin_dir / "gum"
        self.gum.write_text(
            "#!/bin/sh\n"
            'printf \'%s\\n\' "$*" > "$GUM_ARGS_LOG"\n'
            "cat >/dev/null\n"
            'if [ -n "$GUM_SELECTION" ]; then printf \'%s\\n\' "$GUM_SELECTION"; fi\n'
            'exit "${GUM_STATUS:-0}"\n'
        )
        self.gum.chmod(0o755)
        self.env = {
            "HOME": self.tmp.name,
            "PATH": f"{self.bin_dir}:/usr/bin:/bin",
            "GUM_ARGS_LOG": str(self.args_log),
        }

    def select_branch(self, *args, selection="", status="0"):
        script = """
            source "$argv[1]"
            __select_branch $argv[2..]
            set -l picker_status $status
            set -l selected
            if set -q __dotfiles_selected_branches
                set selected $__dotfiles_selected_branches
            end
            printf 'status=%s\\n' $picker_status
            printf 'count=%s\\n' (count $selected)
            printf 'selected=%s\\n' (string join , $selected)
        """
        return subprocess.run(
            [
                "fish",
                "--no-config",
                "-c",
                script,
                str(FUNCTIONS / "__select_branch.fish"),
                *args,
            ],
            env=self.env | {"GUM_SELECTION": selection, "GUM_STATUS": status},
            text=True,
            capture_output=True,
            check=False,
        )

    def test_single_selection_keeps_initial_query_and_limit(self):
        result = self.select_branch(
            "Local branch> ",
            "no",
            "--query",
            "feature",
            "alpha",
            "feature-one",
            selection="feature-one",
        )

        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("status=0", result.stdout)
        self.assertIn("selected=feature-one", result.stdout)
        args = self.args_log.read_text()
        self.assertIn("--fuzzy", args)
        self.assertIn("--value feature", args)
        self.assertIn("--limit=1", args)
        self.assertNotIn("--no-limit", args)

    def test_multi_selection_enables_unlimited_picks(self):
        result = self.select_branch("Delete> ", "yes", "alpha", "beta", selection="alpha\nbeta")

        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("count=2", result.stdout)
        self.assertIn("selected=alpha,beta", result.stdout)
        args = self.args_log.read_text()
        self.assertIn("--fuzzy", args)
        self.assertIn("--no-limit", args)
        self.assertNotIn("--limit=1", args)

    def test_cancel_clears_selection_and_succeeds(self):
        result = self.select_branch("Local branch> ", "no", "alpha", status="130")

        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("status=0", result.stdout)
        self.assertIn("count=0", result.stdout)


if __name__ == "__main__":
    unittest.main()
