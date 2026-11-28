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
- Status: ready | in progress | in review | done | dropped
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

## Index

| Task | Title | Track | Owner | Status | Depends on | Needs |
| --- | --- | --- | --- | --- | --- | --- |
| [T-001](T-001-today-screen.md) | Today screen: save a photo or a note | ui | @Vladis1uV | ready | none | phone |
| [T-002](T-002-digest-screen.md) | Morning digest: run the night step, accept or dismiss | ui | @Vladis1uV | ready | T-001 | phone |
| [T-100](T-100-extraction-fixtures.md) | Extraction fixtures and answer validation | understanding | @Arsen1y24 | ready | T-102 for the fixture files, T-300 for running the tests | build |
| [T-101](T-101-finding-kinds.md) | Recognise the kinds of findings in photos and screenshots | understanding | @Arsen1y24 | ready | T-302 | build |
| [T-102](T-102-fixture-texts.md) | Fixture texts and expected results | understanding | @Ush1su | ready | none | none |
| [T-200](T-200-verify-inbox-storage.md) | Verify inbox storage on the device | actions | @Vladis1uV | ready | T-001 | phone |
| [T-201](T-201-digest-notification.md) | Notify when the digest is ready | actions | @TalaMoana | ready | none | build, then phone check |
| [T-202](T-202-mock-history-and-rarity.md) | Mock user history and rarity scoring | actions | @TalaMoana | ready | T-302 | build, then phone check |
| [T-203](T-203-simulated-call-source.md) | Simulated call and message source | actions | @TalaMoana | ready | T-302 | build |
| [T-300](T-300-unit-test-harness.md) | Unit test harness | conductor | @TalaMoana | ready | none | build |
| [T-301](T-301-readme-and-feedback-log.md) | README skeleton and platform feedback log | conductor | @Ush1su | ready | none | none |
| [T-302](T-302-contract-sources-and-kinds.md) | Extend the contracts for the four features | conductor | @Arsen1y24 | ready | none | build |
| [T-303](T-303-demo-script-and-brief.md) | Demo script and hackathon brief | conductor | @Ush1su | ready | none | none |

## Start order

Tasks with no dependency, one per person, start at the same time:
T-001 (@Vladis1uV), T-302 (@Arsen1y24), T-300 (@TalaMoana), T-102 (@Ush1su).

T-302 goes first because T-101, T-202 and T-203 wait for it.
