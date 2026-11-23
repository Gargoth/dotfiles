# Style Examples

These examples summarize patterns from CJ Rosales's authored PRs and issues in `canonical/kernel-sec-v2`. They are guidance, not text to copy verbatim.

## Small PRs Use `Done`

Small changes use a compact list and a concrete QA command:

```markdown
# Done

- Removed dead CVSS fetch code that don't get called anywhere

# QA

- Run `task test` and assert all tests pass.
```

The grammar can be informal when the meaning is clear. Do not “correct” the voice into generic corporate prose.

## Context-Heavy PRs Use `Summary`

Changes involving an incident, architectural decision, or performance work explain the reason first. A typical opening might establish that the PR follows another PR, addresses a review discussion, or fixes an observed ingestion failure. The body then explains the approach and the tradeoff before the QA section.

For example, the performance work in PR #15 included:

- Why the earlier database optimization did not improve total ingestion time.
- A throughput model defining `m`, `b`, `L`, and `C`.
- The calculation showing where throughput plateaus.
- The chosen configuration and why it included a small buffer.
- Targeted tests and full-ingestion measurements in QA.

Keep that level of detail for decisions reviewers genuinely need to evaluate.

## QA Is Actionable And Evidence-Based

Good QA entries say what to run, what success looks like, and what was run:

```markdown
# QA

- Run `task unit`. All unit tests should pass.
  - Ran: 298 tests passed.
- For those willing to wait, run UCT ingestion with the same checkout and compare the resulting
  throughput with the baseline above.
```

The command or manual procedure comes first. Completed results, screenshots, measurements, and
limitations follow the check they describe. Do not write only “tests passed”; that tells QA what
happened once but not how to verify the PR. Keep the section short when a repository task already
covers the change.

For a CLI check, include the invocation and assertion:

```markdown
- Run `uv run python -m temporal_helpers.run_repo_ranges_workflow --help`. It should list
  `--date-interval`, `--end`, and `--from-first-commit`.
- Run `uv run python -m temporal_helpers.run_repo_ranges_workflow --date-interval "0 days"`.
  It should exit with status 2 before connecting to Temporal.
```

For a manual service check, include prerequisites and a clear result:

```markdown
- Run `task start`, then submit the workflow with `<command>`.
  Confirm the Temporal UI shows one running parent scan and that a second submission is rejected.
  Stop the stack afterward with `task stop`.
  The launcher tests use a fake client.
```

When a check is difficult to reproduce, say so. A prior PR explicitly noted that a full ingestion
could reveal timeout failures but that reproducing the condition depended on variable load. That is
better than implying the expensive check was completed.

## Issues Lead With Evidence

The issue style is useful when a PR fixes a production or ingestion failure:

1. State the concrete failure and where it appeared.
2. Include workflow IDs, file paths, commands, error messages, or representative input.
3. Show reproduction steps or a focused test when available.
4. Explain the suspected root cause.
5. Propose the smallest clear solution and link supporting documentation.

Issue #21 is representative: it describes the failing workflow, includes a complete CVSS attack vector and persistence assertion, identifies the `VARCHAR(100)` limit, and links PostgreSQL documentation supporting a `TEXT` column.

## Voice

The author's voice is direct and lightly conversational:

- “This should be stacked on top of #22.”
- “I initially tried...”
- “For those willing to wait (me), run UCT ingestion.”
- “This is probably a pattern we'll be making use of...”

Use this tone sparingly and naturally. Do not add personal asides where the PR has no reason for them.

## Useful Reference PRs

- PR #4: very small test fix with `Done` and a direct command.
- PR #10: focused test PR with a concise behavior summary and QA.
- PR #13: broad optimization PR with detailed phases, rationale, tests, benchmarks, and limitations.
- PR #15: architecture and throughput reasoning with a collapsible calculation and benchmark comparison.
- PR #23: context around a review discussion, a concrete structured-log example, and targeted verification.
- PR #25: concise incident motivation, a measured threshold, and a candid QA note.
