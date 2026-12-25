---
description: Persist a preference in the right OpenCode or repo instructions
---

Persist this preference: $ARGUMENTS

Route it to the right file: project or internal rules go to the repository's instructions. For cross-project rules, use a matching skill under `~/.config/opencode/skills/` when it is skill-specific, otherwise `~/.config/opencode/AGENTS.md`. Keep global files generic and public-safe, and merge into existing rules instead of adding duplicates.

Follow the preference-capture rules in `AGENTS.md`: in `plan` mode, show the target file and proposed diff without editing; otherwise edit directly and leave the diff uncommitted for review.
