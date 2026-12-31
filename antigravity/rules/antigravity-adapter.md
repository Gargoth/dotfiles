---
trigger: always_on
description: Maps shared AGENTS.md subagent roles and skill loading to Antigravity primitives.
---

# Antigravity Adapter

- **Subagents**: research/explore -> built-in `research`; general worker -> built-in `self`; `clanker`, `escalate`, and `reviewer` -> custom agents via `invoke_subagent`.
- **Skills**: Load matching skills by reading their `SKILL.md` with `read_file`.
