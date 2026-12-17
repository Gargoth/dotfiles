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
   - Use the organization or repositories specified in the notes above (or the current repository's organization when run inside a repo) as the primary scope. Also check `@me` activity in personal and standalone repositories outside that scope.
   - Collect `@me` activity from Monday-Friday: merged PRs, open/updated PRs, submitted reviews, and opened/closed/updated issues. Check PR draft and review states and linked issues where relevant.

Write the report:

- Deduplicate overlapping Jira tickets and GitHub PRs into single bullets. Omit Jira keys unless they add useful context.
- Format GitHub PRs and issues as Markdown links with full URLs: `[#123](https://github.com/org/repo/pull/123)` (or `/issues/123`) for the current/primary repo, `[other-repo #123](https://github.com/org/other-repo/pull/123)` for other repos, and `[name](https://...)` for standalone repos or docs. Place PR links after a colon at the end of a bullet, or inline when natural.
- Group related PRs or tasks under a short parent bullet with nested sub-bullets when helpful. Combine closely related or stacked PRs into a single bullet with comma-separated links or a stack link.
- Describe outcomes in plain, direct, concise English rather than copying PR titles; briefly explain why when helpful. Use past tense for Done and present or imperative for Ongoing and TODO. Avoid bold prefixes, trailing periods, and filler ("comprehensive", "leveraged", "ensured").
- In Ongoing, note a PR's draft or ready-for-review state and linked issue when helpful and supported by the evidence. Summarize reviews with their outcome and a short topic; group small related reviews when useful.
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
