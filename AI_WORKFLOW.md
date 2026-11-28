# AI Workflow

This project uses AI-assisted development. Keep this document current and public-safe. Do not include credentials, tokens, personal data, private endpoints, or confidential prompts.

## Tools used

| Model, agent, MCP server, or Agent Skill | Version or source | Role in the project |
| --- | --- | --- |
| Claude Code with Claude Fable 5.2 | Anthropic CLI | Orchestrator: idea evaluation against the platform, spec, contracts, task files, review at checkpoints. Also wrote the first non-UI slice (PR #1). |
| Worker agents, one per teammate | recorded per task in `orchestration/reports/` | Implementation of one task each, inside one track's paths |
| DevEco CLI (`devecocli`) 1.3.12 | npm `@deveco/deveco-cli` | Build, lint, install, logs, UI inspection and HarmonyOS documentation search for the agents |
| Agent Skills `ohos-app-scaffold`, `ohos-app-dev` | organisers' hackathon setup | Project scaffolding and the build-run-inspect loop |
| Agent Skill `claude-api` | bundled with Claude Code | Request shape for the Claude Messages API used by the product |

## Important prompts and instructions

- `AGENTS.md` - repository-wide hackathon constraints and working agreement.
- `orchestration/prompts/orchestrator.md` - the instruction the orchestrator session works under.
- `orchestration/prompts/worker-kickoff.md` - the prompt every worker agent is started with.
- `orchestration/tasks/` - every task handed to an agent, with its acceptance checks.

## AI-assisted work log

| Date | Tool/model | Request or task | Generated or changed | Human review and validation |
| --- | --- | --- | --- | --- |
| 2026-11-28 | Claude Code, Fable 5.2 | Read the challenge repository; check candidate ideas against the HarmonyOS documentation and the device | Feasibility findings, later recorded in `orchestration/PLATFORM_FACTS.md` | Team discussion; findings tested with a probe app on the Pura 70 |
| 2026-11-28 | Claude Code, Fable 5.2 | Build a probe app for the on-device AI Kits, reminders, calendar and notifications | Separate throwaway project, not in this repository | Run on the Pura 70 by a teammate; results read from the screen |
| 2026-11-28 | Claude Code, Fable 5.2 | First non-UI slice: model, storage, text recognition, cloud extraction, calendar, digest | PR #1 | Build after each step; human review by two teammates, five findings fixed |
| 2026-11-28 | Claude Code, Fable 5.2 | Set up orchestration for four people with one agent each | `orchestration/`, `AGENTS.md`, templates | Human review in the pull request |

Per-task entries from here on are the reports in `orchestration/reports/` and the checkpoints in `orchestration/checkpoints/`.

## Workflow

### Ideation and architecture

Ideas came from the team. The orchestrator agent checked each against the HarmonyOS documentation and, where possible, the real phone, and reported what an ordinary app can and cannot do. Several ideas were dropped on that evidence (cross-device features, reading the gallery, changing the ringer mode). The team chose the idea and the scope.

### Implementation

One orchestrator agent plans and reviews; it does not write feature code. Each teammate runs a worker agent on one task file at a time, on its own branch, inside the paths its track owns. Every task ends with a report and a pull request reviewed by a human. The full agreement is in `orchestration/README.md`.

### Testing and debugging

Every push requires a passing `devecocli build`. Each report states what was checked on the device, on the emulator, or by building only. Human review of PR #1 found five defects that building alone had not shown.

## Unsuccessful approaches

- Phone and watch ideas: the watch was only available at the organisers' desk, Wear Engine approval takes one to two weeks, and distributed APIs need a shared account. Dropped.
- System agent reminders: closed to ordinary apps on phones. Replaced by calendar events.
- On-device entity extraction (Natural Language Kit): missed the date and the place in English text. Replaced by a cloud model.

## Known limitations

- [Product, platform, model, data, testing, or tooling limitation.]

## Lessons learned

- [Concise lesson that would help reproduce or improve the work.]

## AI feature disclosure

Complete this section only if AI is part of the product itself; otherwise write "Not applicable."

- Model or service: [Name/version/provider]
- Inference flow: [On-device, remote, or hybrid; inputs and outputs]
- Data handling and privacy: [What leaves the device, retention, consent, and safeguards]
- Failure and fallback behavior: [How errors, latency, offline use, and unsafe output are handled]
- Evaluation: [Test cases, quality measures, human review, and known model limitations]
