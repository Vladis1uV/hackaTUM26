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

| Task | Track | Status |
| --- | --- | --- |
| [T-001](T-001-today-screen.md) | ui | ready |
| [T-002](T-002-digest-screen.md) | ui | ready |
| [T-100](T-100-extraction-fixtures.md) | understanding | ready |
| [T-101](T-101-finding-kinds.md) | understanding | ready, after T-302 |
| [T-200](T-200-verify-inbox-storage.md) | actions | ready |
| [T-201](T-201-digest-notification.md) | actions | ready |
| [T-202](T-202-mock-history-and-rarity.md) | actions | ready, after T-302 |
| [T-203](T-203-simulated-call-source.md) | actions | ready, after T-302 |
| [T-300](T-300-unit-test-harness.md) | conductor | ready |
| [T-301](T-301-readme-and-feedback-log.md) | conductor | ready |
| [T-302](T-302-contract-sources-and-kinds.md) | conductor | ready, do first |
