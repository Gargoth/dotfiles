#!/usr/bin/env python3
"""Collect transcripts of new top-level OpenCode sessions for /dream.

Stdlib only. Reads the cutoff from memory.md, lists sessions across every
project, exports and redacts the new ones, and prints compact transcripts
plus the cutoff to move to on success. The dream agent writes memory.md;
this script never does.
"""

import json
import re
import subprocess
import sys
import urllib.parse
from datetime import UTC, datetime, timedelta
from pathlib import Path

MEMORY_PATH = Path.home() / ".config" / "opencode" / "memory.md"
DEFAULT_LOOKBACK = timedelta(days=7)
MAX_OUTPUT_BYTES = 200_000
ASSISTANT_TEXT_LIMIT = 1500
PAGE_LIMIT = 50

CUTOFF_RE = re.compile(r"_Consolidated through:\s*(\S+)_")

REDACTIONS = [
    (
        re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----.*?-----END [A-Z ]*PRIVATE KEY-----", re.S),
        "[REDACTED:private-key]",
    ),
    (re.compile(r"\b(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{20,}\b"), "[REDACTED:github-token]"),
    (re.compile(r"\bgithub_pat_[A-Za-z0-9_]{20,}\b"), "[REDACTED:github-token]"),
    (re.compile(r"\bglpat-[A-Za-z0-9_-]{20,}\b"), "[REDACTED:gitlab-token]"),
    (re.compile(r"\bsk-[A-Za-z0-9_-]{20,}\b"), "[REDACTED:api-key]"),
    (re.compile(r"\bxox[abprs]-[A-Za-z0-9-]{10,}\b"), "[REDACTED:slack-token]"),
    (re.compile(r"\b(AKIA|ASIA)[A-Z0-9]{16}\b"), "[REDACTED:aws-key-id]"),
    (re.compile(r"\bAIza[A-Za-z0-9_-]{35}\b"), "[REDACTED:google-api-key]"),
    (
        re.compile(r"\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\b"),
        "[REDACTED:jwt]",
    ),
    (re.compile(r"\b(Bearer|Basic)\s+[A-Za-z0-9._~+/=-]{16,}", re.I), r"\1 [REDACTED:auth]"),
    (re.compile(r"://[^\s/@]+:[^\s/@]+@"), "://[REDACTED:password]@"),
    (
        re.compile(
            r"([A-Za-z0-9_.-]*(?:SECRET|TOKEN|PASSWORD|PASSWD|API[_-]?KEY|ACCESS[_-]?KEY|PRIVATE[_-]?KEY|CREDENTIALS?)"
            r'[A-Za-z0-9_.-]*["\']?\s*[:=]\s*)"((?:[^"\\]|\\.)*)"',
            re.I,
        ),
        r'\1"[REDACTED:value]"',
    ),
    (
        re.compile(
            r"([A-Za-z0-9_.-]*(?:SECRET|TOKEN|PASSWORD|PASSWD|API[_-]?KEY|ACCESS[_-]?KEY|PRIVATE[_-]?KEY|CREDENTIALS?)"
            r"[A-Za-z0-9_.-]*[\"']?\s*[:=]\s*)'((?:[^'\\]|\\.)*)'",
            re.I,
        ),
        r"\1'[REDACTED:value]'",
    ),
    (
        re.compile(
            r"([A-Za-z0-9_.-]*(?:SECRET|TOKEN|PASSWORD|PASSWD|API[_-]?KEY|ACCESS[_-]?KEY|PRIVATE[_-]?KEY|CREDENTIALS?)"
            r'[A-Za-z0-9_.-]*["\']?\s*[:=]\s*)([^\s,;"\']{4,})',
            re.I,
        ),
        r"\1[REDACTED:value]",
    ),
]


def redact(text: str) -> str:
    for pattern, replacement in REDACTIONS:
        text = pattern.sub(replacement, text)
    return text


def read_cutoff() -> datetime:
    if MEMORY_PATH.exists():
        match = CUTOFF_RE.search(MEMORY_PATH.read_text())
        if match:
            try:
                return datetime.fromisoformat(match.group(1))
            except ValueError:
                pass
    return datetime.now(UTC) - DEFAULT_LOOKBACK


def api_get(path: str) -> dict:
    result = subprocess.run(
        ["opencode", "api", "get", path],
        capture_output=True,
        text=True,
        check=True,
        timeout=30,
    )
    return json.loads(result.stdout)


def list_new_sessions(cutoff: datetime) -> list[dict]:
    cutoff_ms = cutoff.timestamp() * 1000
    sessions = []
    cursor = None
    while True:
        path = f"/api/session?order=desc&limit={PAGE_LIMIT}"
        if cursor:
            path += f"&cursor={urllib.parse.quote(str(cursor), safe='')}"
        page = api_get(path)
        items = page.get("data", [])
        if not items:
            break
        done = False
        for item in items:
            if item.get("time", {}).get("updated", 0) <= cutoff_ms:
                done = True
                break
            if item.get("parentID"):
                continue  # subagent session, covered by its parent's transcript
            if item.get("agent") == "dream":
                continue  # a dream's own consolidation run
            sessions.append(item)
        if done:
            break
        cursor = page.get("cursor", {}).get("next")
        if not cursor:
            break
    sessions.reverse()  # oldest first
    return sessions


def export_session(session_id: str) -> dict | None:
    result = subprocess.run(
        ["opencode", "session", "export", session_id],
        capture_output=True,
        text=True,
        check=False,
        timeout=60,
    )
    if result.returncode != 0:
        print(f"warning: could not export {session_id}: {result.stderr.strip()}", file=sys.stderr)
        return None
    raw = result.stdout
    start = min((p for p in (raw.find("{"), raw.find("[")) if p >= 0), default=-1)
    if start < 0:
        return None
    try:
        return json.loads(raw[start:])
    except json.JSONDecodeError as exc:
        print(f"warning: malformed export for {session_id}: {exc}", file=sys.stderr)
        return None


def edited_paths(tool_part: dict) -> str | None:
    if tool_part.get("name") not in ("edit", "write", "patch"):
        return None
    tool_input = (tool_part.get("state") or {}).get("input") or {}
    return tool_input.get("path") or tool_input.get("filePath")


def transcript_markdown(export: dict) -> str:
    info = export.get("info") or {}
    title = redact(info.get("title") or "(untitled)")
    directory = redact((info.get("location") or {}).get("directory") or "?")
    lines = [
        f"# Session {info.get('id')}: {title}",
        f"- Directory: {directory}",
        f"- Updated: {datetime.fromtimestamp(info['time']['updated'] / 1000, tz=UTC).isoformat()}",
        "",
    ]
    for message in export.get("messages", []):
        kind = message.get("type")
        if kind == "user":
            text = redact(message.get("text", "")).strip()
            if text:
                lines.append(f"## user\n{text}\n")
        elif kind == "assistant":
            text_parts = []
            edits = []
            for part in message.get("content", []):
                if part.get("type") == "text":
                    text_parts.append(part.get("text", ""))
                elif part.get("type") == "tool":
                    path = edited_paths(part)
                    if path:
                        edits.append(path)
            text = redact("".join(text_parts)).strip()
            if len(text) > ASSISTANT_TEXT_LIMIT:
                text = (
                    text[:ASSISTANT_TEXT_LIMIT]
                    + f"… [{len(text) - ASSISTANT_TEXT_LIMIT} more chars]"
                )
            if text:
                lines.append(f"## assistant ({message.get('agent', '?')})\n{text}\n")
            for path in edits:
                lines.append(f"> edited `{path}`")
            if edits:
                lines.append("")
    return "\n".join(lines)


def main() -> int:
    cutoff = read_cutoff()
    sessions = list_new_sessions(cutoff)
    if not sessions:
        print(f"No new sessions since {cutoff.isoformat()}.")
        return 0

    output = []
    total_bytes = 0
    included_through = cutoff
    for session in sessions:
        export = export_session(session["id"])
        if export is None:
            continue
        markdown = transcript_markdown(export)
        if total_bytes + len(markdown) > MAX_OUTPUT_BYTES and output:
            break
        output.append(markdown)
        total_bytes += len(markdown)
        included_through = datetime.fromtimestamp(
            session["time"]["updated"] / 1000,
            tz=UTC,
        )

    print("\n---\n".join(output))
    print(f"\nConsolidate through: {included_through.isoformat()}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
