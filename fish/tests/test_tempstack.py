#!/usr/bin/env python3
"""Exercise tempstack against disposable Git repositories."""

import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

FUNCTIONS = Path(__file__).resolve().parents[1] / "functions"
FISH = shutil.which("fish") or "fish"


class TempstackTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.repo = Path(self.tmp.name) / "repo"
        self.repo.mkdir()
        home = Path(self.tmp.name) / "home"
        home.mkdir()
        self.env = os.environ | {
            "HOME": str(home),
            "GIT_CONFIG_NOSYSTEM": "1",
            "GIT_CONFIG_GLOBAL": os.devnull,
            "GIT_AUTHOR_NAME": "Test",
            "GIT_AUTHOR_EMAIL": "test@example.com",
            "GIT_COMMITTER_NAME": "Test",
            "GIT_COMMITTER_EMAIL": "test@example.com",
        }
        self.git("init", "-b", "main")
        self.commit("tracked", "base")
        self.base = self.git("rev-parse", "HEAD")
        self.git("branch", "base")
        self.git("switch", "-c", "feature")
        self.commit("tracked", "fork")
        self.git("switch", "-c", "side")
        self.commit("side-file", "side")
        self.git("switch", "feature")
        self.commit("tracked", "feature")
        self.git("update-ref", "refs/remotes/origin/feature", self.git("rev-parse", "HEAD"))
        self.commit("new-file", "new")
        self.original = self.git("rev-parse", "HEAD")
        self.git("branch", "alias-at-head")

    def git(self, *args):
        result = subprocess.run(
            ["git", *args], cwd=self.repo, env=self.env, text=True, capture_output=True, check=True
        )
        return result.stdout.strip()

    def commit(self, name, content):
        (self.repo / name).write_text(content)
        self.git("add", name)
        self.git("commit", "-m", content)

    def tempstack(self, *args):
        script = 'source "$argv[1]"; source "$argv[2]"; tempstack $argv[3..]'
        return subprocess.run(
            [
                FISH,
                "--no-config",
                "-c",
                script,
                str(FUNCTIONS / "temp.fish"),
                str(FUNCTIONS / "tempstack.fish"),
                *args,
            ],
            cwd=self.repo,
            env=self.env,
            text=True,
            capture_output=True,
            check=False,
        )

    def cleantemp(self, env=None):
        return subprocess.run(
            [
                FISH,
                "--no-config",
                "-c",
                'source "$argv[1]"; cleantemp',
                str(FUNCTIONS / "cleantemp.fish"),
            ],
            cwd=self.repo,
            env=env or self.env,
            text=True,
            capture_output=True,
            check=False,
        )

    def test_selects_first_parent_local_tip_and_preserves_source(self):
        result = self.tempstack()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.git("branch", "--show-current"), "temp")
        self.assertEqual(self.git("rev-parse", "HEAD"), self.base)
        self.assertEqual(self.git("rev-parse", "feature"), self.original)
        self.assertEqual(self.git("config", "--get", "branch.temp.dotfiles-return-to"), "feature")
        self.assertEqual((self.repo / "tracked").read_text(), "feature")
        self.assertEqual(self.git("diff", "--name-only"), "tracked")
        self.assertEqual(self.git("diff", "--cached", "--name-only"), "")
        self.assertIn("?? new-file", self.git("status", "--porcelain"))
        result = self.cleantemp()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.git("branch", "--show-current"), "feature")
        self.assertEqual(self.git("rev-parse", "HEAD"), self.original)
        self.assertEqual(self.git("status", "--porcelain"), "")

    def test_cleantemp_respects_confirmation_cancel_and_accept(self):
        self.git("switch", "feature")
        self.git("branch", "temp")
        self.git("switch", "temp")
        self.commit("extra", "extra")
        self.git("config", "branch.temp.dotfiles-return-to", "feature")
        extra_commit = self.git("rev-parse", "HEAD")
        bin_dir = Path(self.tmp.name) / "bin"
        bin_dir.mkdir()
        gum = bin_dir / "gum"
        env = self.env | {"PATH": f"{bin_dir}:{os.environ['PATH']}"}
        (self.repo / "dirty").write_text("keep")

        gum.write_text(
            "#!/bin/sh\n"
            'case " $* " in\n'
            '  *" --default=false "*) ;;\n'
            '  *) echo "missing --default=false" >&2; exit 64 ;;\n'
            "esac\n"
            "exit 1\n"
        )
        gum.chmod(0o755)
        result = self.cleantemp(env)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Cleanup cancelled.", result.stdout)
        self.assertEqual(self.git("branch", "--show-current"), "temp")
        self.assertEqual(self.git("rev-parse", "HEAD"), extra_commit)
        self.assertEqual((self.repo / "dirty").read_text(), "keep")

        gum.write_text(gum.read_text().replace("exit 1\n", "exit 0\n"))
        result = self.cleantemp(env)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.git("branch", "--show-current"), "feature")
        self.assertNotIn("temp", self.git("branch", "--format=%(refname:short)").splitlines())
        self.assertFalse((self.repo / "dirty").exists())

    def test_ignores_second_parent_tip_of_merge(self):
        self.git("branch", "-D", "alias-at-head")
        self.git("merge", "--no-ff", "side", "-m", "merge side")
        result = self.tempstack()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.git("rev-parse", "HEAD"), self.base)
        self.assertEqual((self.repo / "side-file").read_text(), "side")

    def test_missing_base_leaves_repository_untouched(self):
        self.git("branch", "-D", "main", "base")
        result = self.tempstack()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("No older local branch tip", result.stderr)
        self.assertEqual(self.git("branch", "--show-current"), "feature")
        self.assertEqual(self.git("rev-parse", "HEAD"), self.original)
        self.assertEqual(self.git("status", "--porcelain"), "")

    def test_root_commit_does_not_count_as_its_own_base(self):
        self.git("switch", "main")
        result = self.tempstack()
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(self.git("branch", "--show-current"), "main")
        self.assertEqual(self.git("rev-parse", "HEAD"), self.base)

    def test_temp_accepts_target_ref(self):
        result = subprocess.run(
            [
                FISH,
                "--no-config",
                "-c",
                'source "$argv[1]"; temp "$argv[2]"',
                str(FUNCTIONS / "temp.fish"),
                self.base,
            ],
            cwd=self.repo,
            env=self.env,
            text=True,
            capture_output=True,
            check=False,
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.git("branch", "--show-current"), "temp")
        self.assertEqual(self.git("rev-parse", "HEAD"), self.base)
        self.assertEqual(self.git("rev-parse", "feature"), self.original)
        self.assertEqual(self.git("config", "--get", "branch.temp.dotfiles-return-to"), "feature")

    def test_temp_guards_and_argument_validation(self):
        self.assertNotEqual(self.tempstack("1").returncode, 0)
        (self.repo / "tracked").write_text("unsaved")
        self.assertNotEqual(self.tempstack().returncode, 0)
        self.assertEqual((self.repo / "tracked").read_text(), "unsaved")
        self.git("restore", "tracked")
        self.git("branch", "temp")
        self.assertNotEqual(self.tempstack().returncode, 0)
        self.assertEqual(self.git("rev-parse", "temp"), self.original)
        self.git("switch", "--detach")
        self.assertNotEqual(self.tempstack().returncode, 0)
        self.assertEqual(self.git("rev-parse", "HEAD"), self.original)


if __name__ == "__main__":
    unittest.main()
