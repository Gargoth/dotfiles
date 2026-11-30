import importlib.util
import sys
import unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
MODULE_PATH = REPO / "opencode" / "dream.py"

spec = importlib.util.spec_from_file_location("dream", MODULE_PATH)
dream = importlib.util.module_from_spec(spec)
sys.modules["dream"] = dream
spec.loader.exec_module(dream)


class RedactTest(unittest.TestCase):
    def test_redacts_known_secret_shapes(self):
        cases = {
            "-----BEGIN PRIVATE KEY-----\nabc\n-----END PRIVATE KEY-----": "[REDACTED:private-key]",
            "github_pat_" + "a" * 22: "[REDACTED",
            "ghp_" + "a" * 36: "[REDACTED",
            "sk-" + "a" * 32: "[REDACTED",
            "AKIAABCDEFGHIJKLMNOP": "[REDACTED:aws-key-id]",
            "Bearer " + "a" * 20: "Bearer [REDACTED:auth]",
            "postgres://user:hunter2@host/db": "[REDACTED:password]@host/db",
            'API_KEY="super-secret-value"': "[REDACTED:value]",
            "DB_PASSWORD=hunter2hunter2": "[REDACTED:value]",
        }
        for text, expected_fragment in cases.items():
            self.assertIn(expected_fragment, dream.redact(text), text)

    def test_leaves_ordinary_text_alone(self):
        text = "Use tabs, not spaces. Run `rg` instead of `grep`."
        self.assertEqual(dream.redact(text), text)


class CutoffTest(unittest.TestCase):
    def test_missing_memory_file_falls_back_to_default_lookback(self):
        before = datetime.now(timezone.utc) - dream.DEFAULT_LOOKBACK
        original = dream.MEMORY_PATH
        dream.MEMORY_PATH = Path("/nonexistent/memory.md")
        try:
            cutoff = dream.read_cutoff()
        finally:
            dream.MEMORY_PATH = original
        self.assertLess(abs((cutoff - before).total_seconds()), 5)

    def test_reads_cutoff_from_memory_file(self, tmp_path=None):
        import tempfile
        with tempfile.TemporaryDirectory() as tmp:
            memory = Path(tmp) / "memory.md"
            memory.write_text("# Learned preferences\n_Consolidated through: 2026-11-20T00:00:00+00:00_\n")
            original = dream.MEMORY_PATH
            dream.MEMORY_PATH = memory
            try:
                cutoff = dream.read_cutoff()
            finally:
                dream.MEMORY_PATH = original
            self.assertEqual(cutoff, datetime(2026, 11, 20, tzinfo=timezone.utc))


class TranscriptMarkdownTest(unittest.TestCase):
    def export(self, messages):
        return {
            "info": {
                "id": "ses_x", "title": "Test",
                "location": {"directory": "/tmp/proj"},
                "time": {"updated": 1796019909638},
            },
            "messages": messages,
        }

    def test_keeps_user_text_and_assistant_text_in_full(self):
        markdown = dream.transcript_markdown(self.export([
            {"type": "user", "text": "Use tabs, not spaces."},
            {"type": "assistant", "agent": "build", "content": [
                {"type": "text", "text": "Switching to tabs."},
            ]},
        ]))
        self.assertIn("Use tabs, not spaces.", markdown)
        self.assertIn("Switching to tabs.", markdown)

    def test_drops_reasoning_and_tool_input_output(self):
        markdown = dream.transcript_markdown(self.export([
            {"type": "assistant", "agent": "build", "content": [
                {"type": "reasoning", "text": "secret internal thought"},
                {"type": "tool", "name": "shell", "state": {"input": {"command": "cat .env"}}},
            ]},
        ]))
        self.assertNotIn("secret internal thought", markdown)
        self.assertNotIn("cat .env", markdown)

    def test_keeps_only_edited_paths_from_edit_tools(self):
        markdown = dream.transcript_markdown(self.export([
            {"type": "assistant", "agent": "build", "content": [
                {"type": "tool", "name": "edit", "state": {"input": {"path": "/tmp/proj/a.py"}}},
            ]},
        ]))
        self.assertIn("edited `/tmp/proj/a.py`", markdown)

    def test_drops_idle_and_synthetic_messages(self):
        markdown = dream.transcript_markdown(self.export([
            {"type": "idle", "outcome": "succeeded"},
            {"type": "synthetic", "text": "background result"},
        ]))
        self.assertNotIn("background result", markdown)

    def test_redacts_secrets_in_user_text(self):
        markdown = dream.transcript_markdown(self.export([
            {"type": "user", "text": "key: github_pat_" + "a" * 22},
        ]))
        self.assertNotIn("github_pat_", markdown)

    def test_clips_long_assistant_text(self):
        markdown = dream.transcript_markdown(self.export([
            {"type": "assistant", "agent": "build", "content": [
                {"type": "text", "text": "x" * (dream.ASSISTANT_TEXT_LIMIT + 500)},
            ]},
        ]))
        self.assertIn("more chars", markdown)


class ListNewSessionsTest(unittest.TestCase):
    def test_skips_subagent_and_dream_sessions(self, monkeypatch_target="dream.api_get"):
        pages = [
            {
                "data": [
                    {"id": "s3", "parentID": None, "agent": "build", "time": {"updated": 3000}},
                    {"id": "s2-child", "parentID": "s1", "agent": "explore", "time": {"updated": 2500}},
                    {"id": "s2", "parentID": None, "agent": "dream", "time": {"updated": 2000}},
                ],
                "cursor": {},
            },
        ]
        calls = iter(pages)
        original = dream.api_get
        dream.api_get = lambda path: next(calls)
        try:
            cutoff = datetime.fromtimestamp(1000 / 1000, tz=timezone.utc)
            sessions = dream.list_new_sessions(cutoff)
        finally:
            dream.api_get = original
        self.assertEqual([s["id"] for s in sessions], ["s3"])

    def test_stops_at_cutoff(self):
        cutoff_ms = 2000
        pages = [
            {
                "data": [
                    {"id": "new", "parentID": None, "agent": "build", "time": {"updated": 3000}},
                    {"id": "old", "parentID": None, "agent": "build", "time": {"updated": 1000}},
                ],
                "cursor": {},
            },
        ]
        calls = iter(pages)
        original = dream.api_get
        dream.api_get = lambda path: next(calls)
        try:
            cutoff = datetime.fromtimestamp(cutoff_ms / 1000, tz=timezone.utc)
            sessions = dream.list_new_sessions(cutoff)
        finally:
            dream.api_get = original
        self.assertEqual([s["id"] for s in sessions], ["new"])


if __name__ == "__main__":
    unittest.main()
