# T-305 Bring AI_WORKFLOW.md and the platform feedback up to date

- Track: conductor
- Owner: @Ush1su
- Status: in review (PR #31, follow-up to PR #27)
- Depends on: none

## Goal
`AI_WORKFLOW.md` and the README's platform feedback reflect everything in the reports so
far, so the end of the hackathon needs an update, not a rewrite.

## Paths
`/AI_WORKFLOW.md`, `/README.md` (platform feedback section, and the places that name the model or the key), `/docs/demo-script.md` (checklist only).

## Acceptance
- [ ] Every model and agent named in a report is in the tools table (Claude Opus 5.5 is missing today).
- [ ] The work log has one line per merged task, pointing at its report and pull request.
- [ ] The AI feature disclosure is filled in for the OpenAI model (see `docs/DECISIONS.md`): only recognised text is sent, it goes to a third party, images stay on the phone, and how failures are handled. The README says the same wherever it still names another model.
- [ ] Every item under "Problems with the platform or tooling" in the reports is in the README feedback table.
- [ ] How review found defects is stated with numbers taken from the pull requests.
- [ ] The README says how to reach the "Demo setup" screen and enter an OpenAI key, as the one step a judge needs before the digest works; `docs/demo-script.md` names that screen in its checklist.
- [ ] Checked on: review only; no build needed.

## Out of scope
Changing reports, inventing numbers that are not in the pull requests.

## Pointers
`orchestration/reports/`, `orchestration/checkpoints/`, the merged pull requests.
