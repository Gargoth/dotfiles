import importlib.util
import io
import subprocess
import sys
import unittest
from contextlib import redirect_stderr, redirect_stdout
from datetime import UTC, datetime
from pathlib import Path
from unittest import mock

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
            "API_KEY='super-secret-value'": "'[REDACTED:value]'",
            "password: 'hunter2'": "'[REDACTED:value]'",
            '{"password": "hunter2"}': '"[REDACTED:value]"',
            '{"api_key": "mysecret123"}': '"[REDACTED:value]"',
            "DB_PASSWORD=hunter2hunter2": "[REDACTED:value]",
        }
        for text, expected_fragment in cases.items():
            redacted = dream.redact(text)
            self.assertIn(expected_fragment, redacted, text)
        self.assertNotIn("hunter2", dream.redact('{"password": "hunter2"}'))
        self.assertNotIn("mysecret123", dream.redact('{"api_key": "mysecret123"}'))
        self.assertNotIn("super-secret-value", dream.redact("API_KEY='super-secret-value'"))
        self.assertNotIn("hunter2", dream.redact("password: 'hunter2'"))

    def test_leaves_ordinary_text_alone(self):
        text = "Use tabs, not spaces. Run `rg` instead of `grep`."
        self.assertEqual(dream.redact(text), text)


class CutoffTest(unittest.TestCase):
    def test_missing_memory_file_falls_back_to_default_lookback(self):
        before = datetime.now(UTC) - dream.DEFAULT_LOOKBACK
        original = dream.MEMORY_PATH
        dream.MEMORY_PATH = Path("/nonexistent/memory.md")
        try:
            cutoff = dream.read_cutoff()
        finally:
            dream.MEMORY_PATH = original
        self.assertLess(abs((cutoff - before).total_seconds()), 5)

    def test_reads_cutoff_from_memory_file(self):
        import tempfile

        with tempfile.TemporaryDirectory() as tmp:
            memory = Path(tmp) / "memory.md"
            memory.write_text(
                "# Learned preferences\n_Consolidated through: 2026-11-20T00:00:00+00:00_\n"
            )
            original = dream.MEMORY_PATH
            dream.MEMORY_PATH = memory
            try:
                cutoff = dream.read_cutoff()
            finally:
                dream.MEMORY_PATH = original
            self.assertEqual(cutoff, datetime(2026, 11, 20, tzinfo=UTC))


class TranscriptMarkdownTest(unittest.TestCase):
    def export(self, messages):
        return {
            "info": {
                "id": "ses_x",
                "title": "Test",
                "location": {"directory": "/tmp/proj"},
                "time": {"updated": 1796019909638},
            },
            "messages": messages,
        }

    def test_keeps_user_text_and_assistant_text_in_full(self):
        markdown = dream.transcript_markdown(
            self.export(
                [
                    {"type": "user", "text": "Use tabs, not spaces."},
                    {
                        "type": "assistant",
                        "agent": "build",
                        "content": [
                            {"type": "text", "text": "Switching to tabs."},
                        ],
                    },
                ]
            )
        )
        self.assertIn("Use tabs, not spaces.", markdown)
        self.assertIn("Switching to tabs.", markdown)

    def test_drops_reasoning_and_tool_input_output(self):
        markdown = dream.transcript_markdown(
            self.export(
                [
                    {
                        "type": "assistant",
                        "agent": "build",
                        "content": [
                            {"type": "reasoning", "text": "secret internal thought"},
                            {
                                "type": "tool",
                                "name": "shell",
                                "state": {"input": {"command": "cat .env"}},
                            },
                        ],
                    },
                ]
            )
        )
        self.assertNotIn("secret internal thought", markdown)
        self.assertNotIn("cat .env", markdown)

    def test_keeps_only_edited_paths_from_edit_tools(self):
        markdown = dream.transcript_markdown(
            self.export(
                [
                    {
                        "type": "assistant",
                        "agent": "build",
                        "content": [
                            {
                                "type": "tool",
                                "name": "edit",
                                "state": {"input": {"path": "/tmp/proj/a.py"}},
                            },
                        ],
                    },
                ]
            )
        )
        self.assertIn("edited `/tmp/proj/a.py`", markdown)

    def test_drops_idle_and_synthetic_messages(self):
        markdown = dream.transcript_markdown(
            self.export(
                [
                    {"type": "idle", "outcome": "succeeded"},
                    {"type": "synthetic", "text": "background result"},
                ]
            )
        )
        self.assertNotIn("background result", markdown)

    def test_redacts_secrets_in_user_text(self):
        markdown = dream.transcript_markdown(
            self.export(
                [
                    {"type": "user", "text": "key: github_pat_" + "a" * 22},
                ]
            )
        )
        self.assertNotIn("github_pat_", markdown)

    def test_redacts_secrets_in_session_header(self):
        export = self.export([])
        export["info"]["title"] = "Debug API_KEY='super-secret-value'"
        export["info"]["location"]["directory"] = "/tmp/postgres://user:hunter2@host/db"
        markdown = dream.transcript_markdown(export)
        self.assertNotIn("super-secret-value", markdown)
        self.assertNotIn("hunter2", markdown)
        self.assertIn("'[REDACTED:value]'", markdown)
        self.assertIn("[REDACTED:password]@host/db", markdown)

    def test_clips_long_assistant_text(self):
        markdown = dream.transcript_markdown(
            self.export(
                [
                    {
                        "type": "assistant",
                        "agent": "build",
                        "content": [
                            {"type": "text", "text": "x" * (dream.ASSISTANT_TEXT_LIMIT + 500)},
                        ],
                    },
                ]
            )
        )
        self.assertIn("more chars", markdown)


class ListNewSessionsTest(unittest.TestCase):
    def test_skips_subagent_and_dream_sessions(self):
        pages = [
            {
                "data": [
                    {"id": "s3", "parentID": None, "agent": "build", "time": {"updated": 3000}},
                    {
                        "id": "s2-child",
                        "parentID": "s1",
                        "agent": "explore",
                        "time": {"updated": 2500},
                    },
                    {"id": "s2", "parentID": None, "agent": "dream", "time": {"updated": 2000}},
                ],
                "cursor": {},
            },
        ]
        calls = iter(pages)
        original = dream.api_get
        dream.api_get = lambda path: next(calls)
        try:
            cutoff = datetime.fromtimestamp(1000 / 1000, tz=UTC)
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
            cutoff = datetime.fromtimestamp(cutoff_ms / 1000, tz=UTC)
            sessions = dream.list_new_sessions(cutoff)
        finally:
            dream.api_get = original
        self.assertEqual([s["id"] for s in sessions], ["new"])

    def test_paginates_multiple_pages_and_url_encodes_cursor(self):
        pages = [
            {
                "data": [
                    {"id": "s3", "parentID": None, "agent": "build", "time": {"updated": 4000}},
                ],
                "cursor": {"next": "a/b+c=d&e=1"},
            },
            {
                "data": [
                    {"id": "s2", "parentID": None, "agent": "build", "time": {"updated": 3000}},
                ],
                "cursor": {},
            },
        ]
        seen_paths = []
        calls = iter(pages)

        def fake_api_get(path):
            seen_paths.append(path)
            return next(calls)

        with mock.patch.object(dream, "api_get", side_effect=fake_api_get):
            cutoff = datetime.fromtimestamp(1000 / 1000, tz=UTC)
            sessions = dream.list_new_sessions(cutoff)

        self.assertEqual([s["id"] for s in sessions], ["s2", "s3"])
        self.assertEqual(len(seen_paths), 2)
        self.assertIn("cursor=a%2Fb%2Bc%3Dd%26e%3D1", seen_paths[1])


class ExportSessionTest(unittest.TestCase):
    def test_malformed_json_logs_warning_and_returns_none(self):
        completed = subprocess.CompletedProcess(
            args=["opencode", "session", "export", "ses_bad"],
            returncode=0,
            stdout="{not valid json",
            stderr="",
        )
        stderr = io.StringIO()
        with (
            mock.patch.object(dream.subprocess, "run", return_value=completed),
            redirect_stderr(stderr),
        ):
            result = dream.export_session("ses_bad")

        self.assertIsNone(result)
        self.assertIn("warning:", stderr.getvalue())
        self.assertIn("ses_bad", stderr.getvalue())


class MainTruncationTest(unittest.TestCase):
    def test_truncation_advances_cutoff_only_to_last_included_session(self):
        # Arrange
        cutoff = datetime.fromtimestamp(1, tz=UTC)
        sessions = [
            {"id": "s1", "time": {"updated": 2000}},
            {"id": "s2", "time": {"updated": 3000}},
            {"id": "s3", "time": {"updated": 4000}},
        ]

        def fake_export(session_id):
            ts = {"s1": 2000, "s2": 3000, "s3": 4000}[session_id]
            return {
                "info": {
                    "id": session_id,
                    "title": f"Title {session_id}",
                    "location": {"directory": "/tmp/proj"},
                    "time": {"updated": ts},
                },
                "messages": [{"type": "user", "text": "x" * 100}],
            }

        two_session_len = len(dream.transcript_markdown(fake_export("s1"))) * 2
        stdout = io.StringIO()

        # Act
        with (
            mock.patch.object(dream, "read_cutoff", return_value=cutoff),
            mock.patch.object(dream, "list_new_sessions", return_value=sessions),
            mock.patch.object(dream, "export_session", side_effect=fake_export),
            mock.patch.object(dream, "MAX_OUTPUT_BYTES", two_session_len + 10),
            redirect_stdout(stdout),
        ):
            rc = dream.main()

        # Assert
        output = stdout.getvalue()
        self.assertEqual(rc, 0)
        self.assertIn("# Session s1:", output)
        self.assertIn("# Session s2:", output)
        self.assertNotIn("# Session s3:", output)
        expected_cutoff = datetime.fromtimestamp(3000 / 1000, tz=UTC).isoformat()
        self.assertIn(f"Consolidate through: {expected_cutoff}", output)


if __name__ == "__main__":
    unittest.main()
