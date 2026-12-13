---
description: Draft a weekly progress report from Jira and GitHub activity
agent: plan
---

Draft a weekly progress report for the current week's Monday through Friday (compute exact `YYYY-MM-DD` dates from today; if run on a weekend, use the Monday-Friday that just ended).
Extra scope, repos, or notes: $ARGUMENTS

Gather read-only data in parallel:

1. **Jira** (via Atlassian MCP, when configured):
   - Call `getAccessibleAtlassianResources` for `cloudId` and `atlassianUserInfo` for the current user.
   - Query assigned issues with `searchJiraIssuesUsingJql` (assigned to the current user and updated since Monday, or currently open/in-progress/blocked/todo).
   - For issues updated this week, inspect `getJiraIssue` with `expand: "changelog"` to catch exact status changes during Monday-Friday.
   - If the Atlassian MCP server is unavailable or unauthenticated, note that briefly and continue with GitHub.
2. **GitHub** (via `gh` CLI):
   - Scope to the `canonical` org (`org:canonical`) by default unless the notes above explicitly ask to include other repositories or orgs.
   - Collect `@me` activity from Monday-Friday: merged PRs, open/updated PRs, submitted reviews, and opened/closed/updated issues.

Write the report:

- Deduplicate overlapping Jira tickets and GitHub PRs into single bullets, keeping ticket keys and PR links inline when helpful.
- Format GitHub PRs and issues as Markdown links with full URLs: `[#123](https://github.com/org/repo/pull/123)` (or `/issues/123`) for the current/primary repo, `[other-repo #123](https://github.com/org/other-repo/pull/123)` for other repos, and `[name](https://...)` for standalone repos or docs.
- Group related PRs or tasks under a short parent bullet with nested sub-bullets when helpful.
- Match CJ's writing style: plain, direct, concise English; concrete outcomes; no bold prefixes, no trailing periods, no filler ("comprehensive", "leveraged", "ensured").
- Never invent work, blockers, or TODOs; use `- (none)` when a section is empty.
- Do not modify any files, Jira tickets, or GitHub items.

Return the report in a fenced `markdown` code block with these exact headings:

```markdown
## Done

- 

## Ongoing

- 

## Blockers

- 

## TODO

- 
```
