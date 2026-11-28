# Tasks

One file per task: `T-NNN-<slug>.md`. Numbers are grouped by track so two people can add
tasks without colliding: `ui` 001-099, `understanding` 100-199, `actions` 200-299,
`conductor` 300-399.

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

| Task | Title | Track | Owner | Status | Depends on | Device |
| --- | --- | --- | --- | --- | --- | --- |
| [T-001](T-001-today-screen.md) | Today screen: save a photo or a note | ui | @Vladis1uV | ready | none | owner |
| [T-002](T-002-digest-screen.md) | Morning digest: run the night step, accept or dismiss | ui | @Vladis1uV | ready | T-001 | owner |
| [T-100](T-100-extraction-fixtures.md) | Extraction fixtures and answer validation | understanding | @Arsen1y24 | ready | T-300 | not needed |
| [T-101](T-101-finding-kinds.md) | Recognise the kinds of findings in photos and screenshots | understanding | @Arsen1y24 | ready | T-302 | not needed |
| [T-200](T-200-verify-inbox-storage.md) | Verify inbox storage on the device | actions | @Vladis1uV | ready | T-001 | owner |
| [T-201](T-201-digest-notification.md) | Notify when the digest is ready | actions | @TalaMoana | ready | none | check by @Vladis1uV |
| [T-202](T-202-mock-history-and-rarity.md) | Mock user history and rarity scoring | actions | @TalaMoana | ready | T-302 | check by @Vladis1uV |
| [T-203](T-203-simulated-call-source.md) | Simulated call and message source | actions | @TalaMoana | ready | T-302 | not needed |
| [T-300](T-300-unit-test-harness.md) | Unit test harness | conductor | @Ush1su | ready | none | not needed |
| [T-301](T-301-readme-and-feedback-log.md) | README skeleton and platform feedback log | conductor | @Ush1su | ready | none | not needed |
| [T-302](T-302-contract-sources-and-kinds.md) | Extend the contracts for the four features | conductor | @Ush1su | ready | none | not needed |

## Start order

Four tasks have no dependency and can start at the same time, one per person:
T-001 (@Vladis1uV), T-302 (@Ush1su), T-100 (@Arsen1y24), T-201 (@TalaMoana).

T-302 goes first for the conductor track because T-101, T-202 and T-203 wait for it.
