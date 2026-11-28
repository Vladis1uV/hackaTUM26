# T-305 Bring AI_WORKFLOW.md and the platform feedback up to date

- Track: conductor
- Owner: @Ush1su
- Status: to do
- Depends on: none

## Goal
`AI_WORKFLOW.md` and the README's platform feedback reflect everything in the reports so
far, so the end of the hackathon needs an update, not a rewrite.

## Paths
`/AI_WORKFLOW.md`, `/README.md` (platform feedback section only).

## Acceptance
- [ ] Every model and agent named in a report is in the tools table (Claude Opus 5.5 is missing today).
- [ ] The work log has one line per merged task, pointing at its report and pull request.
- [ ] The AI feature disclosure is filled in for the model the team decided on (see `docs/DECISIONS.md`): what is sent, what is not, where it runs, failure behaviour.
- [ ] Every item under "Problems with the platform or tooling" in the reports is in the README feedback table.
- [ ] How review found defects is stated with numbers taken from the pull requests.
- [ ] Checked on: review only; no build needed.

## Out of scope
Changing reports, inventing numbers that are not in the pull requests.

## Pointers
`orchestration/reports/`, `orchestration/checkpoints/`, the merged pull requests.
