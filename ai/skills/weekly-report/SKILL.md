---
name: weekly-report
description: Draft a weekly progress report from Jira and GitHub activity for the current week's Monday through Friday. Use when asked for a weekly report, status update, or progress summary.
---

# Weekly Report

Draft a weekly progress report for the current week's Monday through Friday (compute exact `YYYY-MM-DD` dates from today; if run on a weekend, use the Monday-Friday that just ended). Do not modify any files, Jira tickets, or GitHub items.

Gather read-only data in parallel:

1. **Jira** (via Atlassian MCP, when configured):
   - Call `getAccessibleAtlassianResources` for `cloudId` and `atlassianUserInfo` for the current user.
   - Query assigned issues with `searchJiraIssuesUsingJql` (assigned to the current user and updated since Monday, or currently open/in-progress/blocked/todo).
   - For issues updated this week, inspect `getJiraIssue` with `expand: "changelog"` to catch exact status changes during Monday-Friday.
   - If the Atlassian MCP server is unavailable or unauthenticated, note that briefly and continue with GitHub.
2. **GitHub** (via `gh` CLI):
   - Use the requested org/repos (or the current repository's org) as the primary scope, plus `@me` activity in personal and standalone repos.
   - Collect `@me` activity from Monday-Friday: merged PRs, open/updated PRs, submitted reviews, and opened/closed/updated issues (with draft/review states and linked issues where relevant).

Write the report in plain, concise English (no filler, bold prefixes, or trailing periods; past tense for Done, present/imperative for Ongoing and TODO):

- Deduplicate overlapping Jira tickets and GitHub PRs into single bullets. Omit Jira keys unless they add useful context.
- Format GitHub links as `[#123](https://github.com/org/repo/pull/123)` (or `/issues/123`) for the primary repo, `[other-repo #123](https://github.com/org/other-repo/pull/123)` for other repos, and `[name](https://...)` for standalone repos or docs.
- Group related or stacked PRs concisely; use `- (none)` when a section is empty; never invent work, blockers, or TODOs.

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
