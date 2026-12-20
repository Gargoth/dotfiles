---
name: simplify-language
description: Simplify overcomplicated text and make the intent or reason clear. Load before rewriting, tightening, shortening, or cleaning up code comments, docblocks, test descriptions, docs, READMEs, PR writeups, plans, messages, or chat explanations, or when removing filler, history, or jargon from existing text.
---

# Simplify Language

Rewrite text so a busy reader understands the point on the first pass.

## Rules

- **Lead with the why**: state the reason, intent, or what is being solved or tested before explaining mechanics.
- **Use plain words**: replace jargon, abstract phrasing, and dense wording with everyday language.
- **Cut filler and history**: drop redundant phrases, throat-clearing, and anything the code or context already makes obvious. Describe the current state, not what an earlier version or another layer used to do.
- **Keep it brief and scannable**: use 1-2 short lines for comments and docblocks; use short sentences or a concise numbered list for explanations; match surrounding repo style.
- **Preserve meaning**: simplify the wording without dropping real facts, constraints, edge cases, ordering guarantees, or technical accuracy.

## Applying It

- **Target given** (files, diff, comments, or pasted text): rewrite that target directly, or show the rewritten text when in read-only/plan mode.
- **No target given**: simplify the explanation, draft, comments, or docs you just produced.
