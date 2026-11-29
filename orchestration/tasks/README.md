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
| [T-006](T-006-morning-and-plans-screens.md) | Morning and Plans screens | ui | @Vladis1uV | to do | emulator + phone |
| [T-501](T-501-system-app-build-and-run.md) | System-app build, sign and run on the emulator | conductor | @Arsen1y24 | to do | emulator |
| [T-110](T-110-recognition-abstraction.md) | Recognition: real on the phone, simulated on the emulator | understanding | @Arsen1y24 | to do | build |
| [T-210](T-210-gallery-watcher.md) | Gallery watcher: a new photo becomes a capture | actions | @TalaMoana | blocked by T-110, T-501 | emulator |
| [T-109](T-109-night-fixtures.md) | Fixtures for the night ranker | understanding | @Ush1su | to do | none |
| [T-206](T-206-items-and-ranking.md) | Item store and ranking rules | actions | @TalaMoana | to do | build |
| [T-207](T-207-night-service-and-demo-user.md) | Night service and the mock user | actions | @TalaMoana | blocked by T-206 | build, emulator; phone check by @Vladis1uV |
| [T-104](T-104-real-model-run.md) | Run the night fixtures against the OpenAI model | understanding | @Arsen1y24 | blocked by T-109 | build, OpenAI key |
| [T-308](T-308-documents-final-pass.md) | Final pass over the README and the demo script | conductor | @Ush1su | blocked by T-006 | none |
| [T-107](T-107-extractor-loose-ends.md) | Remove the code the night ranker replaced | understanding | @Arsen1y24 | blocked by T-006 | build |
| [T-306](T-306-submission.md) | Submission package | conductor | @Vladis1uV | blocked by T-104, T-006, T-308 | phone |

### Done

| Task | Title | Owner | Left open |
| --- | --- | --- | --- |
| [T-108](done/T-108-night-ranker.md) | Night ranker: one model call for the whole day | @Arsen1y24 | the fixtures were not run against the service, see T-104 |
| [T-001](done/T-001-today-screen.md) | Today screen: save a photo or a note | @Vladis1uV | — |
| [T-002](done/T-002-digest-screen.md) | Morning digest: run the night step, accept or dismiss | @Vladis1uV | success path with the real model passed on the Pura 70 on 2026-11-29 (report T-005) |
| [T-100](done/T-100-extraction-fixtures.md) | Extraction fixtures and answer validation | @Arsen1y24 | — |
| [T-101](done/T-101-finding-kinds.md) | Recognise the kinds of findings in photos and screenshots | @Arsen1y24 | — |
| [T-102](done/T-102-fixture-texts.md) | Fixture texts and expected results | @Ush1su | — |
| [T-201](done/T-201-digest-notification.md) | Notify when the digest is ready | @TalaMoana | Pura 70 check passed (report T-200) |
| [T-202](done/T-202-mock-history-and-rarity.md) | Mock user history and rarity scoring | @TalaMoana | Pura 70 check passed (report T-200) |
| [T-203](done/T-203-simulated-call-source.md) | Simulated call and message source | @TalaMoana | — |
| [T-204](done/T-204-inbox-reader-follows-contract.md) | Never lose an inbox that cannot be read | @TalaMoana | the set-aside check on the Pura 70 was not run; it is part of T-207 |
| [T-300](done/T-300-unit-test-harness.md) | Unit test harness | @TalaMoana | — |
| [T-301](done/T-301-readme-and-feedback-log.md) | README skeleton and platform feedback log | @Ush1su | — |
| [T-302](done/T-302-contract-sources-and-kinds.md) | Extend the contracts for the four features | @Arsen1y24 | — |
| [T-303](done/T-303-demo-script-and-brief.md) | Demo script and hackathon brief | @Ush1su | — |
| [T-307](done/T-307-model-endpoint-contract.md) | Extractor interface and the OpenAI key in the contracts | @Arsen1y24 | — |
| [T-003](done/T-003-screenshot-input-and-source-labels.md) | Screenshot input and a label for every source | @Vladis1uV | — |
| [T-004](done/T-004-demo-mode-and-rarity-in-digest.md) | Demo mode and rarity in the digest | @Vladis1uV | — |
| [T-005](done/T-005-hidden-demo-setup.md) | Hidden demo setup for the model key | @Vladis1uV | the README does not name the gesture yet, see T-308 |
| [T-106](done/T-106-openai-extractor.md) | Extractor for the OpenAI model | @Arsen1y24 | the fixtures were not run against the service, see T-104 |
| [T-200](done/T-200-verify-inbox-storage.md) | Device checks left open by merged tasks | @Vladis1uV | closed with one check not run: the set-aside of a corrupt inbox, moved to T-207 |
| [T-304](done/T-304-readme-walkthrough.md) | Follow the README from a clean clone | @Arsen1y24 | the setup commands miss the organisers' prompt, see T-308 |
| [T-305](done/T-305-ai-workflow-upkeep.md) | Bring AI_WORKFLOW.md and the platform feedback up to date | @Ush1su | the documents describe the digest flow; T-308 brings them to the redesign |
| [T-105](done/T-105-host-a-model.md) | Host a small open model and measure it on the fixtures | @Ush1su | dropped: the team chose an OpenAI model with an API key |
| [T-205](done/T-205-stored-capture-repairs.md) | Repair stored captures without undoing the user's choice | @TalaMoana | dropped: accept and dismiss are replaced by tasks and plans |

## Start order

Two layers run in parallel: the **night-run redesign** (CP-03) and the **emulator pivot**
(CP-04). They meet in T-006.

**Pivot — start first, it unblocks the input path:**

- @Arsen1y24: **T-501** (the system build/sign/run flow — everyone needs it to test on the emulator), then **T-110** (recognition: real vs simulated).
- @TalaMoana: **T-210** (gallery watcher) after T-110 and T-501.

**Night run — continues:**

- @TalaMoana: **T-206**, then **T-207**.
- @Ush1su: **T-109** fixtures.
- @Vladis1uV: **T-006** screens (on sample items first; the input items need T-210, the night items need T-206/T-207).

**Then:** T-104 after T-109; T-308 after T-006; T-306 last; T-107 only if there is time
before the freeze.

The digest flow on `main` keeps working until T-006 replaces it. If the pivot is not working
on the emulator at the cut-off the team sets, the submission falls back to the digest flow on
the phone.
