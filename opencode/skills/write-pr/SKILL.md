---
name: write-pr
description: Draft GitHub pull request titles and descriptions in CJ Rosales's evidence-first style. Use when writing, revising, or reviewing a PR description, especially when the user asks to write a PR, summarize a branch, or prepare a PR for GitHub.
---

# Write PRs

Write pull request titles and descriptions in the author's established style: direct, conversational, technically specific, and grounded in evidence. The result should read like a useful explanation to a reviewer, not release notes or marketing copy.

Return the PR description in a fenced `markdown` code block so it can be copied and pasted. Keep any title and assistant commentary outside the block. Use a longer outer fence if the description contains code blocks.

## Workflow

Before drafting:

1. Read the repository's `AGENTS.md`, contribution guidance, and relevant service documentation.
2. Inspect the complete diff against the intended base branch, not only the latest commit.
3. Read the branch commits and identify the user-visible or operational reason for the change.
4. Look for related issues, PRs, review discussions, and stacked-branch relationships. Use `gh` when GitHub context is available.
5. Identify tests actually run, their results, benchmark data, screenshots, migrations, manual checks, and known limitations.

Do not invent a test result, benchmark, screenshot, link, issue relationship, implementation detail, or personal observation. If evidence is missing, write a useful suggested QA step or ask for the missing fact instead of presenting it as completed.

## Title

Use a concise conventional-style title when the scope is clear:

```text
<type>(<scope>): <imperative or descriptive change>
```

Common types in this repository include `feat`, `fix`, `test`, `refactor`, and `chore`. Keep the title specific enough to identify the meaningful change. Preserve an existing title if it is already accurate unless the user asks for alternatives.

## Description Shape

Keep the writeup simple and concise. Default to `# Done` and `# QA`, adding context or other sections only when reviewers need them:

- Use `# Done` to list completed changes concisely, usually as a few bullets.
- Use `# Summary` for a PR that needs motivation, architecture, tradeoffs, history, or substantial explanation. Explain the problem and approach before listing details.
- Use both when useful: a short context paragraph or `# Summary`, followed by `# Done` for the concrete changes.
- Use `# QA` for both shapes. Start with repeatable commands or complete manual procedures, state
  concise expected outcomes, and include evidence only when it adds useful information.

Add sections only when the change benefits from them. Useful additions include `# Problem`, `# Proposed Solution`, `# Design Notes`, or `# Benchmark`. Do not add headings merely to make a template look complete.

### Small PR pattern

```markdown
# Done

- <specific completed change>
- <specific completed change>

# QA

- Run `<command>`. <Expected result>
- <Known limitation, if relevant.>
```

### Context-heavy PR pattern

```markdown
<Why this change exists, including related PRs, issues, or stack position.>

# Summary

<What changed and how it addresses the problem. Explain important decisions and tradeoffs.>

# Done

- <specific implementation change>
- <tests, migrations, or supporting changes>

# QA

- Run `<command>`. All tests should pass.
- <Manual check or benchmark, including the expected result, if relevant.>
- <Checks not run and why, if relevant.>
```

## Voice and Detail

- Prefer plain, direct sentences over polished corporate language.
- Avoid semicolons. Use separate sentences or commas instead.
- Avoid LLM-style filler and stock phrases such as “comprehensive,” “robust,” “seamless,”
  “leverages,” “ensures,” “in order to,” and “it should be noted.” Use the concrete behavior or
  result instead.
- Prefer short sentences and familiar words. Do not add framing, repetition, or generic claims just
  to make the description sound complete.
- Explain why a change is needed before describing low-level implementation when the reason is not obvious.
- Use first person occasionally for design reasoning: “I chose...” or “I initially tried...”. Do not force first-person narration into every section.
- Be candid about uncertainty, limitations, and follow-up work.
- Preserve useful informal phrasing when it communicates intent, but avoid jokes that obscure the technical point.
- Use nested bullets for related implementation details, but keep the hierarchy shallow.
- Include code blocks for commands, representative inputs, error messages, or focused examples.
- Link to related PRs, issues, documentation, review discussions, and external technical references when those links are available.
- Include tables, collapsible `<details>` sections, screenshots, or benchmark comparisons only when they help reviewers understand a meaningful result or decision.
- Keep small changes small. A cleanup or dead-code removal should not receive an elaborate essay.

## QA Rules

QA should be actionable and honest:

- Prefer repository tasks such as `task unit`, `task integration`, `task test`, `task lint`, and `task format` when they cover the change.
- Lead with what QA can run. Substantive QA items should include a concrete command or a short
  manual procedure, plus the expected result. A results-only statement such as “tests passed” is
  not a QA step.
- Keep QA proportional to the change. Prefer one main repository test command and a focused command
  only when it adds useful context. Do not turn every covered behavior into a separate QA step.
- Include prerequisites, setup, inputs, and assertions when a manual check needs them, but do not
  write speculative procedures for checks that were not performed or are not useful to reviewers.
- Mention targeted test paths when they help reviewers focus on regression coverage, and provide
  the exact runnable command rather than only naming the files.
- Use “Run...” for a check the reviewer should perform. Include actual results only when they add
  useful evidence, such as benchmark measurements or a meaningful observed state. Do not include
  routine test pass counts in PR writeups because they become stale as the suite changes.
- Include expected outcomes such as “all tests should pass,” an exit status, a CLI output, a schema
  shape, a workflow state, or a measurable behavior.
- Distinguish automated test evidence from manual verification when that context matters.
- Do not leave reviewers to design fixtures, write scripts, or construct complex test repositories. Add those scenarios as automated regression tests instead.
- Inspect existing tests before claiming coverage. Distinguish checks that already cover the changed behavior from checks that only exercise nearby or unchanged behavior, and explicitly identify missing coverage.
- Call out known failures, environmental requirements, and expensive checks when they materially
  affect confidence. Do not add generic notes about checks that were not run.
- For performance work, show the relevant before/after measurements and explain the workload or limitations. Do not claim general improvements from a narrow benchmark.

## Stacked PRs and Follow-ups

Put stack relationships near the beginning:

```markdown
This should be stacked on top of #<number>.
```

Explain what prerequisite behavior is supplied by the earlier PR when it affects review or testability. For follow-up work, state what the earlier PR did and what this PR adds rather than repeating the entire history.

## Final Review

Before returning the draft:

1. Confirm every bullet maps to a changed file, commit, issue, or observed behavior.
2. Confirm the title matches the actual scope and uses the repository's conventional style where appropriate.
3. Confirm the writeup is simple, uses `Done` and `QA` by default, and adds context only when needed.
4. Confirm QA gives reviewers executable commands or complete manual procedures and concise expected
    results, while staying proportional to the change. Include actual results only when they add
    useful evidence.
5. Confirm QA claims distinguish completed checks from suggested checks, and that any screenshots,
    benchmarks, and manual observations have evidence. Do not add routine test pass counts.
6. Remove generic filler, duplicate explanations, and unsupported claims. Put the description in a copyable fenced `markdown` block.

When asked to create or update the GitHub PR, draft and inspect the content first, then use `gh` only after the user has requested the GitHub action. Do not create or edit a PR merely because the user asked for a draft.
