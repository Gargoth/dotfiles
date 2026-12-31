---
name: write-pr
description: Draft GitHub pull request titles and descriptions in an evidence-first style. Use when writing, revising, or reviewing a PR title or description, especially when the user asks to write a PR, summarize a branch, or prepare a PR for GitHub.
---

# Write PRs

Write PR titles and descriptions in a direct, conversational, technically specific, evidence-first style that reads like a useful explanation to a reviewer rather than release notes or marketing copy.

Return the PR description in a fenced `markdown` code block (use a longer outer fence if it contains inner code blocks), keeping the title and commentary outside the block. Always include the fence, even for short descriptions.

## Workflow

1. Read the repository's `AGENTS.md`, contribution guidance, and relevant service documentation.
2. Inspect the full diff against the intended base branch (not only the latest commit) and read branch commits for the user-visible or operational reason for the change.
3. Check related issues, PRs, review discussions, and stacked-branch relationships (using `gh` when GitHub context is available).
4. Gather actual tests run, results, benchmarks, screenshots, migrations, manual checks, and known limitations.
5. Never invent a test result, benchmark, screenshot, link, issue relationship, implementation detail, or observation. When evidence is missing, write a useful suggested QA step or ask for the missing fact instead of presenting it as completed.
6. When asked to create or update a GitHub PR, draft and inspect the content first, then run `gh` only after the user explicitly requests the GitHub action. Drafting a PR never authorizes creating or editing one.

## Title

Use an imperative conventional-style title when the scope is clear: `<type>(<scope>): <imperative or descriptive change>` (`feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `build`, `ci`, `perf`, `style`). Always start the title with the type prefix, keep it specific to the meaningful change, and preserve an accurate existing title unless asked for alternatives.

## Description Shape

Default to `# Done` and `# QA`, adding context or extra sections (`# Summary`, `# Problem`, `# Proposed Solution`, `# Design Notes`, `# Benchmark`) only when reviewers need motivation, architecture, tradeoffs, or history—never to pad a template. Frame every PR strictly against its base branch: never write revision-to-revision phrasing (describing edits between earlier drafts of the same PR). For stacked PRs, place `This should be stacked on top of #<number>.` near the top and explain prerequisite behavior when it affects review or testability; for follow-ups, state what the earlier PR did and what this PR adds without repeating full history. Count the diff before writing: when tests make up a large share of a PR's diff (about a third or more), always add a short line near the top showing a rough production vs. test (and docs, if notable) split using rounded figures (for example, `Diff size: ~500 prod lines, ~1,100 test lines.`) so reviewers are not put off by the headline count. Avoid exact `+X / -Y` counts or deletion parentheticals like `(-740)`, which go stale on small follow-up edits. Put one-time rollout sequences and transition notes in the PR description; keep repo docs focused on current setup, operation, and ongoing safety rules.

```markdown
<Optional: stack note ("This should be stacked on top of #<number>."), diff-size note when tests are a large share of the diff, or brief context/why.>

# Summary <!-- Optional: include only when motivation, architecture, or tradeoffs need explanation -->

<What changed, how it solves the problem, and key decisions or tradeoffs.>

# Done

- <specific completed change>
- <tests, migrations, or supporting changes>

# QA

- Run `<command>`. <Concise expected outcome.>
- <Manual check, benchmark, or material limitation, if relevant.>
```

## Voice and Detail

- Use plain, direct, short sentences and familiar words; keep small changes small (a cleanup does not need an essay).
- Keep the opening to 2–3 plain-English sentences covering what changed and the concrete benefit it gives us (not just mechanics). When `# Summary` is needed, write short prose on the why and tradeoffs instead of a second bullet list that duplicates `# Done`. Write `# Done` bullets in plain English without bolding prefixes, trailing periods, or symbol-name lists, and prefer compact `# QA` commands (e.g. `make check`) over long test file paths.
- Avoid semicolons; use separate sentences or commas instead.
- Cut LLM filler and stock phrases ("comprehensive", "robust", "seamless", "leverages", "ensures", "in order to", "it should be noted"); state concrete behavior or results instead.
- Explain why a change is needed before low-level details when the reason is not obvious.
- Justify dependency minimum versions with evidence of when the needed feature shipped; do not cite an unrelated patch fix.
- Use first person occasionally for design reasoning ("I chose...", "I initially tried...") without forcing it everywhere.
- Be candid about uncertainty, limitations, and follow-up work; keep informal phrasing when clear, but avoid jokes that obscure the technical point.
- Keep nested bullets shallow; use code blocks for commands, representative inputs, error messages, or focused examples.
- Link related PRs, issues, docs, discussions, and references when available; include tables, `<details>`, screenshots, or benchmarks only when they clarify a meaningful result or decision.

## QA Rules

- Prefer repository tasks (`task unit`, `task integration`, `task test`, `task lint`, `task format`) when they cover the change. Use the repository's test command from `package.json` or task config when one exists (for example, the `test` script run as `npm test`).
- Lead with what QA can run: concrete commands or complete manual procedures (with prerequisites, setup, inputs, and assertions when needed) plus expected outcomes (e.g., "all tests should pass", exit status, CLI output, schema shape, workflow state, measurable behavior). Always include at least one bullet of the form "Run `<command>`" using the repository's test command when one exists (otherwise name the closest runnable check), even when tests have not been run; never replace the command with a prose description like "run the tests". Never write results-only statements like "tests passed" or speculative unperformed procedures.
- Keep QA proportional: prefer one main repository test command and a focused command only when it adds value; do not list every covered behavior separately. Give exact runnable commands for targeted test paths rather than only naming files.
- Use "Run..." for reviewer checks. Include actual results only when they add useful evidence (benchmarks, observed state); omit routine test pass counts since they go stale.
- Distinguish automated evidence from manual verification and completed checks from suggested ones.
- Never leave reviewers to build fixtures, scripts, or complex test repos—add automated regression tests instead.
- Inspect existing tests before claiming coverage; distinguish checks covering changed behavior from nearby/unchanged checks, and call out missing coverage.
- Note material failures, environmental requirements, and expensive checks. Avoid phrases like "not run here"; present remaining checks as reviewer actions without implying they passed.
- For any PR with a significant performance improvement—whether intentional or incidental—make the gain obvious in the writeup with before/after measurements, workload scope, and limitations (plus the next bottleneck when known); do not generalize from a narrow benchmark.
