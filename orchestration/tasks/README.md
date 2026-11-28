# Tasks

One file per task: `T-NNN-<slug>.md`. Finished tasks are kept in `done/`. Numbers are grouped by track so two people can add
tasks without colliding: `ui` 001-099, `understanding` 100-199, `actions` 200-299,
`conductor` 300-399.

Tasks are assigned by what each person can run (see "Who can run what" in the orchestration README), not by track. The track only says which paths the task may touch.

Only the orchestrator adds or rewrites task files. If a task turns out to be wrong, say so
in the report; do not edit the task.

## Template

```markdown
# T-NNN <title>

- Track: ui | understanding | actions | conductor
- Owner: <github login>
- Status: to do | blocked by T-NNN | in progress | in review | done | dropped
- Depends on: <task ids, or none>

## Goal
What exists or works when this is done, in one or two sentences.

## Paths
The files and folders this task may create or change.

## Acceptance
- [ ] An observable check.
- [ ] `devecocli build` passes.
- [ ] Checked on: device | emulator | build only (say which, and why).

## Out of scope
What a reasonable agent might add and must not.

## Pointers
Contracts, files and facts worth reading first.
```

## Status values

- `to do`: not started, nothing in the way. Take it.
- `blocked by T-NNN`: not started, waits for the named tasks to be merged.
- `in progress`: a branch exists.
- `in review`: a pull request is open.
- `done`: merged into `main`.
- `dropped`: will not be done; the task file says why.

## Index

Open tasks are in this folder. A task moves to [`done/`](done/) at the checkpoint after it
is merged; nothing is deleted, because the task files are part of the AI workflow record.

### Open

| Task | Title | Track | Owner | Status | Needs |
| --- | --- | --- | --- | --- | --- |
| [T-003](T-003-screenshot-input-and-source-labels.md) | Screenshot input and a label for every source | ui | @Vladis1uV | in review (PR #22) | phone |
| [T-004](T-004-demo-mode-and-rarity-in-digest.md) | Demo mode and rarity in the digest | ui | @Vladis1uV | in review (PR #21) | phone |
| [T-005](T-005-hidden-demo-setup.md) | Hidden demo setup for the model key | ui | @Vladis1uV | to do | phone |
| [T-104](T-104-real-model-run.md) | Run the fixtures against the OpenAI model | understanding | @Arsen1y24 | blocked by T-106 | build, OpenAI key |
| [T-106](T-106-openai-extractor.md) | Extractor for the OpenAI model | understanding | @Arsen1y24 | to do | build |
| [T-200](T-200-verify-inbox-storage.md) | Device checks left open by merged tasks | actions | @Vladis1uV | in review (PR #23) | phone |
| [T-304](T-304-readme-walkthrough.md) | Follow the README from a clean clone | conductor | @Arsen1y24 | in review (PR #25) | build |
| [T-305](T-305-ai-workflow-upkeep.md) | Bring AI_WORKFLOW.md and the platform feedback up to date | conductor | @Ush1su | to do | none |
| [T-306](T-306-submission.md) | Submission package | conductor | @Vladis1uV | blocked by T-004, T-005, T-104, T-200, T-304, T-305 | phone |

### Done

| Task | Title | Owner | Left open |
| --- | --- | --- | --- |
| [T-001](done/T-001-today-screen.md) | Today screen: save a photo or a note | @Vladis1uV | — |
| [T-002](done/T-002-digest-screen.md) | Morning digest: run the night step, accept or dismiss | @Vladis1uV | merged; the success path with a working model is not verified, see T-200 and T-106 |
| [T-100](done/T-100-extraction-fixtures.md) | Extraction fixtures and answer validation | @Arsen1y24 | — |
| [T-101](done/T-101-finding-kinds.md) | Recognise the kinds of findings in photos and screenshots | @Arsen1y24 | — |
| [T-102](done/T-102-fixture-texts.md) | Fixture texts and expected results | @Ush1su | — |
| [T-201](done/T-201-digest-notification.md) | Notify when the digest is ready | @TalaMoana | merged; the device check on the Pura 70 is still open, see T-200 |
| [T-202](done/T-202-mock-history-and-rarity.md) | Mock user history and rarity scoring | @TalaMoana | merged; the device check on the Pura 70 is still open, see T-200 |
| [T-203](done/T-203-simulated-call-source.md) | Simulated call and message source | @TalaMoana | — |
| [T-204](done/T-204-inbox-reader-follows-contract.md) | Never lose an inbox that cannot be read | @TalaMoana | Pura 70 check, part of T-200 |
| [T-300](done/T-300-unit-test-harness.md) | Unit test harness | @TalaMoana | — |
| [T-301](done/T-301-readme-and-feedback-log.md) | README skeleton and platform feedback log | @Ush1su | — |
| [T-302](done/T-302-contract-sources-and-kinds.md) | Extend the contracts for the four features | @Arsen1y24 | — |
| [T-303](done/T-303-demo-script-and-brief.md) | Demo script and hackathon brief | @Ush1su | — |
| [T-307](done/T-307-model-endpoint-contract.md) | Extractor interface and the OpenAI key in the contracts | @Arsen1y24 | — |
| [T-105](done/T-105-host-a-model.md) | Host a small open model and measure it on the fixtures | @Ush1su | dropped: the team chose an OpenAI model with an API key |

## Start order

In review now: T-004, T-003, T-200 (@Vladis1uV), T-304 (@Arsen1y24).

Nothing in the way:

- @Arsen1y24: T-106
- @Vladis1uV: T-005, after T-004 and T-003 are merged (same pages)
- @Ush1su: T-305, its README part after T-304 is merged

Then: T-104 after T-106; T-306 last.
