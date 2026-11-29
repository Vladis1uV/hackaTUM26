# Orchestration

Four people, each with their own coding agent, build one app in parallel. This folder is
how they stay out of each other's way, and it is the evidence for `AI_WORKFLOW.md`.

**State on 2026-11-29:** the loop below ran from the start until CP-05 and its tasks (T-600 to
T-604). After that, with the deadline close, the team switched to fast mode: one agent, small
pull requests without task files, reports or new unit tests (PRs #59 to #66; see `AGENTS.md`).
The loop is kept here as the record.

## Roles

| Role | Who | Does | Does not |
| --- | --- | --- | --- |
| Orchestrator | one agent session, run by @Vladis1uV | writes the spec, contracts and tasks; reviews reports and PRs; writes checkpoints | write feature code |
| Worker | one agent session per task, run by the track owner | implements exactly one task inside its track's paths | edit shared files or another track |
| Human owner | the teammate running the agent | reviews the diff, tests on the device, merges | hand the agent a task that has no task file |

## Tracks

A track is a set of paths, not a person. Path ownership is in
[`AGENTS.md`](../AGENTS.md#ownership): a task names one track and may touch only that
track's paths.

| Track | Scope |
| --- | --- |
| `ui` | screens, components, text resources, entry points for user input |
| `understanding` | turning a saved photo or note into structured meaning |
| `actions` | storage, the digest run, calendar and notifications |
| `conductor` | spec, contracts, shared config, tests, CI, README, submission |

## Who can run what

Tasks are assigned by capability: a task goes to someone who can run what it needs.

| Person | Phone and emulator | DevEco Studio (can build) | Gets |
| --- | --- | --- | --- |
| @Vladis1uV | yes | yes | everything that must run on the phone or emulator; device checks on others' pull requests; runs the orchestrator |
| @TalaMoana | emulator only | yes | code verified by build, tests and the emulator |
| @Arsen1y24 | emulator only | yes | code verified by build, tests and the emulator |
| @Ush1su | no | no | work that needs no toolchain: fixtures and test data, documentation, demo script, review |

A task states what it needs in the index under "Needs". When a task owned by someone
without the phone still needs a device check, @Vladis1uV runs it on the pull request and
writes the result there.

## The loop

1. **Task.** The orchestrator writes `tasks/T-NNN-<slug>.md` from the template in
   [`tasks/README.md`](tasks/README.md). No task file, no work.
2. **Branch.** The owner creates `<track>/T-NNN-<slug>` from `main` and starts a fresh agent
   with the prompt in [`prompts/worker-kickoff.md`](prompts/worker-kickoff.md).
3. **Work.** Small commits, each prefixed `[T-NNN]`. The build must pass before every push.
4. **Report.** The agent writes `reports/T-NNN.md` from the template in
   [`reports/README.md`](reports/README.md) as the last commit of the branch.
5. **PR.** The owner opens a PR to `main`, checks the diff and the device behaviour, and
   merges once a second teammate has looked at it.
6. **Checkpoint.** Every two to three hours the orchestrator reads the new reports and PR
   diffs, compares them with [`SPEC.md`](SPEC.md), and writes `checkpoints/CP-NN.md`:
   what landed, what drifted, what is re-planned.

## Rules that prevent collisions

- One task, one branch, one agent session, one PR.
- `main` always builds. A PR that breaks the build is not merged.
- Shared files (see `AGENTS.md`) change only in `conductor` tasks. A worker that needs a
  shared change stops and asks for it in its report under "Needs from others".
- A contract change is its own task. Nobody widens a contract inside a feature PR.
- A worker that finishes early does not pick up extra scope; it reports and stops.

## Where things are

| File | Purpose |
| --- | --- |
| [`SPEC.md`](SPEC.md) | what we build, the demo scenario, what we do not build |
| [`CONTRACTS.md`](CONTRACTS.md) | the interfaces between tracks |
| [`PLATFORM_FACTS.md`](PLATFORM_FACTS.md) | what was verified on the real phone, so nobody rediscovers it |
| `tasks/`, `reports/`, `checkpoints/` | the working record; finished tasks move to `tasks/done/` at the next checkpoint |
| `prompts/` | the prompts the agents are started with |
| [`../docs/DECISIONS.md`](../docs/DECISIONS.md) | one line per cross-track decision |
