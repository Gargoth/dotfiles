# Learned preferences
_Consolidated through: 2026-11-30T05:17:37.966000+00:00_

## Code
- Explain complex regex capture groups individually in docblocks, using a consistent numbering convention; include useful boundary examples not already illustrated by unit tests (2026-11-23).
- Prefer typed relational tables with database-enforced constraints over JSONB for structured relational metadata where data integrity matters (2026-11-24).
- Include concrete stored-value examples in domain-record documentation so readers understand what the record represents (2026-11-24).
- Add brief purpose docstrings to test helpers when their names and signatures do not explain the setup or assertion they encapsulate (2026-11-24).
- Prefer named shell-script flags such as `--base VALUE --head VALUE` over positional arguments for readability and fewer invocation mistakes (2026-11-30).
- Keep tests for a distinct model in their own test module rather than appending them to another model's tests (2026-11-30).

## Reviews
- Prefer smaller, logically cohesive PRs over fewer large ones; make independent changes standalone rather than forcing them into a stack, without splitting inseparable changes (2026-11-30).
- Use plain, behavior-based test names rather than issue numbers or jargon such as "phantom statuses" (2026-11-23, confirmed 2026-11-24).
- Justify dependency minimum versions with evidence of when the required feature shipped; do not conflate an unrelated patch fix with the feature minimum (2026-11-26).
- Distinguish concrete deployment-breaking bug fixes from defensive contract tightening; keep the latter out of CI/test improvements unless separately agreed (2026-11-27).

## Writing (PRs, commits, docs)
- Put one-time rollout sequences and transition narratives in PR writeups; keep repository documentation focused on current configuration, operation, and ongoing safety constraints (2026-11-27).

## Communication
- In stacked-branch plans, distinguish fixes inherited through rebasing from separate changes needed on each branch; avoid ambiguous "on each branch" wording (2026-11-24).
- Explain unfamiliar infrastructure in plain language and concrete actions; unpack what broad steps such as "configure connections" actually entail (2026-11-25).
- Keep technical detail, but explain it in simple, concise language; use precise terms when useful (2026-12-04).
- Clearly label illustrative filenames and configuration examples; distinguish them from files or settings actually found in the checkout (2026-11-26).
- Prefer a clear deliverable-and-scope catch-up over repeated progress updates that obscure what is complete, missing, or blocked (2026-11-25).

## Workflow
- Put reusable development guidance in the relevant skills first, then add applicable repository-specific guidance to the repository (2026-11-24).
- Leave the user's active main checkout untouched while agents work; use session-owned worktrees instead of switching, stashing, or editing that checkout (2026-11-30).
- Treat stack order as review order, not an execution dependency graph; develop independently testable slices in parallel worktrees (2026-11-25).
- Keep requested deliverables in the agreed stack when blocked; isolate the actual blocker rather than dropping the deliverable or blocking unrelated work (2026-11-25).
- Bring test-runner prerequisites forward with the first affected tests so intermediate stack layers do not introduce a temporarily worse testing experience (2026-11-27).

## Ready to promote
- (none)
