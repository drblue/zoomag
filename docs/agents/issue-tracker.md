# GitHub Issues

Product requirements and implementation tickets live in GitHub Issues for
`drblue/zoomag`. Use the GitHub CLI from this checkout. Verify the target with
`gh repo view --json nameWithOwner` before publishing.

## Specifications and tickets

- Publish a spec or ticket with `gh issue create --title "..." --body-file <path>`.
- Read a ticket with `gh issue view <number> --comments`. List open tickets with
  `gh issue list` and filter by triage label with `--label`.
- Link implementation tickets to their spec with `gh issue create --parent <number>`.
  Record a dependency with `gh issue edit <child> --add-blocked-by <blocker>`.
  Work can begin once all blockers are closed.
- Apply the vocabulary in [Triage labels](triage-labels.md) using
  `gh issue edit <number> --add-label <label>` or `--remove-label <label>`.
- Record decisions in issue comments. To close a ticket, post the resolution
  with `gh issue comment <number> --body-file <path>`, then run `gh issue close <number>`.

**PRs as a request surface: no.**

## Wayfinder

Use an issue labelled `wayfinder:map` for the map and one sub-issue per ticket.
Label each child by type (`wayfinder:research`, `wayfinder:prototype`,
`wayfinder:grilling` or `wayfinder:task`). In map order, pick the first open
child with no assignee and no open blockers, then assign it to yourself.
Post the answer, close the child and link the result in the map's decision history.
