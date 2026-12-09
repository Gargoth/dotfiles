#!/usr/bin/env python3
"""Exercise the local prompt and editing bindings in isolated Fish sessions."""

import fcntl
import os
import pty
import select
import shutil
import subprocess
import tempfile
import termios
import time
import unittest
from pathlib import Path

FISH_DIR = Path(__file__).resolve().parents[1]
FISH = shutil.which("fish") or "fish"
TEMP_DIR = Path("/tmp/opencode") if Path("/tmp/opencode").is_dir() else FISH_DIR / "tests"


class PromptAndExpansionsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(dir=TEMP_DIR)
        self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name)
        config = self.home / ".config/fish"
        (config / "conf.d").mkdir(parents=True)
        (config / "functions").mkdir()
        shutil.copy(FISH_DIR / "config.fish", config)
        for name in ("fish_prompt.fish", "text_expansions.fish"):
            shutil.copy(FISH_DIR / "conf.d" / name, config / "conf.d")
        for name in (
            "fish_prompt.fish",
            "_dotfiles_expand_dots.fish",
            "_dotfiles_expand_bang.fish",
            "_dotfiles_expand_lastarg.fish",
        ):
            shutil.copy(FISH_DIR / "functions" / name, config / "functions")
        self.env = {
            "HOME": str(self.home),
            "XDG_CONFIG_HOME": str(self.home / ".config"),
            "XDG_DATA_HOME": str(self.home / ".local/share"),
            "XDG_CACHE_HOME": str(self.home / ".cache"),
            "XDG_STATE_HOME": str(self.home / ".local/state"),
            "TMPDIR": str(self.home),
            "PATH": f"{Path(FISH).parent}:/usr/bin:/bin",
            "TERM": "xterm",
        }

    def fish(self, script, cwd=None, interactive=True):
        args = [FISH]
        if interactive:
            args.append("--interactive")
        return subprocess.run(
            args + ["--command", script],
            env=self.env,
            cwd=cwd or self.home,
            capture_output=True,
            text=True,
            check=True,
            timeout=10,
        ).stdout

    def test_startup_installs_bindings_and_switches_modes(self):
        output = self.fish("""
            printf 'mode=%s\\n' $fish_key_bindings
            bind --user --mode default . >/dev/null; and exit 1
            for key in . ! '$'
                bind --mode insert $key
            end
            set -g fish_key_bindings fish_default_key_bindings
            printf 'mode=%s\\n' $fish_key_bindings
            bind --user --mode insert . >/dev/null; and exit 1
            for key in . ! '$'
                bind --mode default $key
            end
            set -g fish_key_bindings fish_vi_key_bindings
            bind --user --mode default . >/dev/null; and exit 1
            bind --mode insert .
        """)
        self.assertIn("mode=fish_vi_key_bindings", output)
        self.assertIn("mode=fish_default_key_bindings", output)
        for key, name in ((".", "dots"), ("!", "bang"), (r"\$", "lastarg")):
            self.assertIn(f"bind -M insert {key} _dotfiles_expand_{name}", output)
            self.assertIn(f"bind {key} _dotfiles_expand_{name}", output)
        self.assertEqual(output.count("_dotfiles_expand_dots"), 3)

    def test_setting_change_events_and_prompt_renderer(self):
        output = self.fish("""
            set -g dotfiles_prompt_multiline false
            printf 'single=<%s>\\n' $_dotfiles_prompt_newline
            set -g dotfiles_prompt_multiline true
            printf 'multi=<%s>\\n' $_dotfiles_prompt_newline
            set -g dotfiles_prompt_color_pwd red
            test "$_dotfiles_prompt_color_pwd" = "$(set_color red)"; or exit 1
            set -g _dotfiles_prompt_color_pwd ''
            set -g _dotfiles_prompt_color_git ''
            set -g _dotfiles_prompt_color_duration ''
            set -g dotfiles_prompt_color_normal ''
            set -g dotfiles_prompt_prefix_pwd 'path:'
            set -g _dotfiles_prompt_pwd 'project'
            set -g $_dotfiles_prompt_git 'branch '
            set -g VIRTUAL_ENV_PROMPT venv
            set -g _dotfiles_prompt_cmd_duration '2s '
            set -g _dotfiles_prompt_status '>'
            fish_prompt
        """)
        self.assertIn("single=<>\n", output)
        self.assertIn(r"multi=<\n>", output)
        self.assertIn("path:project branch (venv) 2s > ", output)

    def test_git_status_updates_and_exit_cleans_universal_variable(self):
        subprocess.run(
            ["git", "init", "-q", "-b", "test-branch", str(self.home / "repo")],
            env=self.env,
            check=True,
            timeout=10,
        )
        repo = self.home / "repo"
        subprocess.run(
            [
                "git",
                "-c",
                "user.name=Test",
                "-c",
                "user.email=test@example.com",
                "commit",
                "-q",
                "--allow-empty",
                "-m",
                "initial",
            ],
            env=self.env,
            cwd=repo,
            check=True,
            timeout=10,
        )
        output = self.fish(
            """
            _dotfiles_prompt_pwd
            set -q _dotfiles_prompt_skip_git_prompt; and exit 1
            _dotfiles_prompt_prompt
            wait $_dotfiles_prompt_last_pid
            set -U sync_guard 1
            set -eU sync_guard
            printf 'name=%s\\nvalue=%s\\n' $_dotfiles_prompt_git $$_dotfiles_prompt_git
            set -g dotfiles_prompt_ignored_git_paths $PWD
            set -q _dotfiles_prompt_skip_git_prompt; or exit 1
        """,
            cwd=repo,
        )
        lines = output.splitlines()
        name = next(line[line.index("name=") :] for line in lines if "name=" in line)
        value = next(line for line in lines if line.startswith("value="))
        self.assertTrue(name.startswith("name=_dotfiles_prompt_git_"))
        self.assertIn("test-branch", value)
        self.assertEqual(
            self.fish(f"set -q {name[5:]}; and echo found; or echo clean", interactive=False),
            "clean\n",
        )

    def test_interactive_expansions(self):
        master, slave = pty.openpty()
        self.addCleanup(os.close, master)

        def claim_terminal():
            os.setsid()
            fcntl.ioctl(slave, termios.TIOCSCTTY, 0)

        env = self.env | {"TERM": "dumb"}
        process = subprocess.Popen(
            [FISH, "--interactive"],
            stdin=slave,
            stdout=slave,
            stderr=slave,
            cwd=self.home,
            env=env,
            preexec_fn=claim_terminal,  # noqa: PLW1509
        )
        os.close(slave)
        self.addCleanup(self.stop_shell, process)

        def send(command, expected=None):
            os.write(master, (command + "\n").encode())
            output = b""
            deadline = time.monotonic() + 8
            while True:
                start = output.find(expected.encode()) if expected else 0
                if start >= 0 and b"READY> " in output[start:]:
                    return output.decode(errors="replace")
                remaining = deadline - time.monotonic()
                if remaining <= 0 or not select.select([master], [], [], remaining)[0]:
                    self.fail(f"Fish did not reach prompt: {output!r}")
                output += os.read(master, 65536)

        send("function fish_prompt; printf '%s%s' READY '> '; end")
        send("printf 'VALUE=<%s>\\n' ...", "VALUE=<../..>")
        send("printf 'VALUE=<%s>\\n' .", "VALUE=<.>")
        send("printf 'HISTORY=<%s>\\n' last_argument", "HISTORY=<last_argument>")
        send("!!", "HISTORY=<last_argument>")
        send("printf 'VALUE=<%s>\\n' !$", "VALUE=<last_argument>")

    @staticmethod
    def stop_shell(process):
        if process.poll() is None:
            process.terminate()
        try:
            process.wait(timeout=2)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait(timeout=2)


if __name__ == "__main__":
    unittest.main()
