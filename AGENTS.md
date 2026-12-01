## Git workflow

- Do all work on `dev` or on a short-lived feature branch based on `dev`.
  Small, self-contained changes can go directly on `dev`. For larger changes,
  use a feature branch and target `dev` when merging it back.
- Always commit completed work. Keep each commit focused on one logical
  change and write a descriptive commit message in English.
- Publish each branch to GitHub with an upstream and push completed commits
  throughout the work.
- Record user-visible additions, changes and fixes in `CHANGELOG.md` under
  the matching app version and build number when making the change.

## Agent skills

### Issue tracker

Track product requirements and implementation work in GitHub Issues for
`drblue/zoomag`. See [Issue tracker](docs/agents/issue-tracker.md).

### Triage labels

Use the five standard labels defined in [Triage labels](docs/agents/triage-labels.md).

### Domain docs

Zoomag uses one root glossary and one directory for architecture decisions.
See [Domain documentation](docs/agents/domain.md).
