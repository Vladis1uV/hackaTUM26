# Tasks

One file per task: `T-NNN-<slug>.md`. Numbers are grouped by track so two people can add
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

| Task | Title | Track | Owner | Status | Needs |
| --- | --- | --- | --- | --- | --- |
| [T-001](T-001-today-screen.md) | Today screen: save a photo or a note | ui | @Vladis1uV | done | phone |
| [T-002](T-002-digest-screen.md) | Morning digest: run the night step, accept or dismiss | ui | @Vladis1uV | to do | phone |
| [T-003](T-003-screenshot-input-and-source-labels.md) | Screenshot input and a label for every source | ui | @Vladis1uV | blocked by T-204 | phone |
| [T-004](T-004-demo-mode-and-rarity-in-digest.md) | Demo mode and rarity in the digest | ui | @Vladis1uV | blocked by T-002, T-202, T-203 | phone |
| [T-100](T-100-extraction-fixtures.md) | Extraction fixtures and answer validation | understanding | @Arsen1y24 | to do | build |
| [T-101](T-101-finding-kinds.md) | Recognise the kinds of findings in photos and screenshots | understanding | @Arsen1y24 | blocked by T-103 | build |
| [T-102](T-102-fixture-texts.md) | Fixture texts and expected results | understanding | @Ush1su | done | none |
| [T-103](T-103-fixtures-for-new-kinds.md) | Bring the fixtures in line with the new contract | understanding | @Ush1su | to do | none |
| [T-104](T-104-real-model-run.md) | Run the fixtures against the real model | understanding | @Arsen1y24 | blocked by T-101 | build, API key |
| [T-200](T-200-verify-inbox-storage.md) | Verify inbox storage on the device | actions | @Vladis1uV | blocked by T-204 | phone |
| [T-201](T-201-digest-notification.md) | Notify when the digest is ready | actions | @TalaMoana | done, phone check open | build, then phone check |
| [T-202](T-202-mock-history-and-rarity.md) | Mock user history and rarity scoring | actions | @TalaMoana | to do | build, then phone check |
| [T-203](T-203-simulated-call-source.md) | Simulated call and message source | actions | @TalaMoana | blocked by T-204 | build |
| [T-204](T-204-inbox-reader-follows-contract.md) | Inbox reader follows the contract and never loses an unreadable inbox | actions | @TalaMoana | to do | build, emulator |
| [T-300](T-300-unit-test-harness.md) | Unit test harness | conductor | @TalaMoana | done | build |
| [T-301](T-301-readme-and-feedback-log.md) | README skeleton and platform feedback log | conductor | @Ush1su | done | none |
| [T-302](T-302-contract-sources-and-kinds.md) | Extend the contracts for the four features | conductor | @Arsen1y24 | done | build |
| [T-303](T-303-demo-script-and-brief.md) | Demo script and hackathon brief | conductor | @Ush1su | done | none |
| [T-304](T-304-readme-walkthrough.md) | Follow the README from a clean clone | conductor | @Arsen1y24 | to do | build |
| [T-305](T-305-ai-workflow-upkeep.md) | Bring AI_WORKFLOW.md and the platform feedback up to date | conductor | @Ush1su | to do | none |
| [T-306](T-306-submission.md) | Submission package | conductor | @Vladis1uV | blocked by T-004, T-304, T-305 | phone |

## Start order

Ready now, with nothing in the way:

- @Vladis1uV: T-002
- @TalaMoana: T-204 first (three tasks wait for it), then T-202
- @Arsen1y24: T-100, T-304
- @Ush1su: T-103, T-305

Then: T-101 after T-103; T-203, T-003 and T-200 after T-204; T-104 after T-101;
T-004 after T-002, T-202 and T-203; T-306 last.
