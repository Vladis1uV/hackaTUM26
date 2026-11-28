# Worker kickoff prompt

Paste this into a fresh agent session, with the task id filled in.

```text
You are a worker on the hackaTUM 2026 team repository. Your task is orchestration/tasks/T-NNN-<slug>.md.

Before you write anything, read AGENTS.md, orchestration/CONTRACTS.md,
orchestration/PLATFORM_FACTS.md and your task file. The spec is in orchestration/SPEC.md.

Work only inside the paths your task lists. They belong to your track; every other path
belongs to someone working in parallel. If the task needs a change to a shared file, a
contract, or another track's code, do not make it: finish what you can, and describe the
change you need in your report under "Needs from others".

Create the branch <track>/T-NNN-<slug> from main. Commit in small steps, each message
starting with [T-NNN]. Run `devecocli build` before every push and do not push a failing
build. Do not commit signing configuration, keys or anything from .env.

When the acceptance checks pass, or you cannot go further, write
orchestration/reports/T-NNN.md from the template in orchestration/reports/README.md as
your last commit, push, and stop. Say plainly what you verified on a device, what you
verified only by building, and what you did not check.
```
