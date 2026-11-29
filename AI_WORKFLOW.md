# AI Workflow

This project uses AI-assisted development. Keep this document current and public-safe. Do not include credentials, tokens, personal data, private endpoints, or confidential prompts.

State of this document: everything merged into `main` up to pull request [#30]. Brought
up to date in task T-305 ([#27]) and corrected in a follow-up ([#31]) after its review.

To update it later: add one work-log line per newly merged task, add its pull request to
the review table, recount the totals under that table, and check that every agent named
in a new report is in the tools table.

## Tools used

| Model, agent, MCP server, or Agent Skill | Version or source | Role in the project |
| --- | --- | --- |
| Claude Code with Claude Fable 5.2 | Anthropic CLI | Orchestrator: idea evaluation against the platform, spec, contracts, task files, review at checkpoints. Also wrote the first non-UI slice ([#1]). Worker agent for T-102, T-201, T-202, T-203, T-204, T-300, T-301, T-303 and T-305. |
| Claude Code with Claude Opus 5.5 | Anthropic CLI | Worker agent for T-001, T-002, T-003, T-004, T-005, T-100, T-101, T-106, T-200, T-302, T-304 and T-307. |
| Claude Code subagents | started by the T-305 worker session, same model as that session | Review of the T-305 changes in rounds, two subagents each: one recounted the numbers in this file from the pull requests, the other checked the README and the disclosure against the code and the reports. The first round reported after the teammate's review; its fixes and the later rounds are in report T-305. |
| Codex with GPT-6 and GPT-6.1-sol | named by the reviewers in the reviews on [#11] (GPT-6) and [#27] (GPT-6.1-sol) | Review of two pull requests: the first one for T-302 against the task's acceptance list, and the one for T-305 against the code. |
| DevEco CLI (`devecocli`) 1.3.12 | npm `@deveco/deveco-cli` | Build, lint, install, logs, UI inspection and HarmonyOS documentation search for the agents |
| Agent Skills `ohos-app-scaffold`, `ohos-app-dev` | organisers' hackathon setup | Project scaffolding and the build-run-inspect loop |
| Agent Skill `claude-api` | bundled with Claude Code | Request shape for the Claude Messages API, used when the first extractor was written ([#1]). The digest has since been switched to an OpenAI model ([#30]); see "AI feature disclosure". |

Each report in `orchestration/reports/` names the agent and model that did the task. The
models used inside the product are not development tools; they are in "AI feature
disclosure" below.

## Important prompts and instructions

- `AGENTS.md` - repository-wide hackathon constraints and working agreement.
- `orchestration/prompts/orchestrator.md` - the instruction the orchestrator session works under.
- `orchestration/prompts/worker-kickoff.md` - the prompt every worker agent is started with.
- `orchestration/tasks/` - every task handed to an agent, with its acceptance checks. The orchestrator moves finished tasks to `orchestration/tasks/done/`.
- `orchestration/reports/README.md` - the template every worker agent reports in.

## AI-assisted work log

All entries are from 2026-11-28, except the follow-up to T-305, which was written in the
night to 2026-11-29. A pull request number links to the pull request; the
last column says what was checked and by whom. Counts of review findings are explained
under "Review" below.

### Before the task scheme

| Tool/model | Request | Generated or changed | Human review and validation |
| --- | --- | --- | --- |
| Claude Code, Fable 5.2 | Read the challenge repository; check candidate ideas against the HarmonyOS documentation and the device | Feasibility findings, later recorded in `orchestration/PLATFORM_FACTS.md` | Team discussion; findings tested with a probe app on the Pura 70 |
| Claude Code, Fable 5.2 | Build a probe app for the on-device AI Kits, reminders, calendar and notifications | Separate throwaway project, not in this repository | Run on the Pura 70 by a teammate; results read from the screen |
| Claude Code, Fable 5.2 | First non-UI slice: model, storage, text recognition, cloud extraction, calendar, digest | [#1] | Build after each step. Review on the pull request from two teammates' accounts in four rounds: 10 findings, 8 fixed before the merge, 2 still open |
| Claude Code, Fable 5.2 | Set up orchestration for four people with one agent each | `orchestration/`, `AGENTS.md`, templates ([#2], merged into the branch of [#1]) | It reached `main` with [#1]. One comment from the author's account after the merge: reviewed, no changes requested |

### Merged tasks

One line per task merged into `main`, in task order.

| Task | Tool/model | Generated or changed | Report | Pull request | Human review and validation |
| --- | --- | --- | --- | --- | --- |
| T-001 Today screen: save a photo or a note | Claude Code, Opus 5.5 | `pages/Index.ets`, `components/CaptureRow.ets`, strings and colours | [T-001](orchestration/reports/T-001.md) | [#6] | Build and lint; note path on the emulator, driven by the agent; photo path on the Pura 70 by hand. Review: 3 findings, 2 fixed, 1 became task T-204. A photo after a restart was checked on the phone later, in T-200 |
| T-002 Morning digest: run the night step, accept or dismiss | Claude Code, Opus 5.5 | `pages/DigestPage.ets`, `pages/Index.ets`, `components/DigestRow.ets`, `components/DigestFormat.ets`, strings and colours, 8 unit tests | [T-002](orchestration/reports/T-002.md) | [#16] | Build, lint, 31 unit tests; failure path on the emulator with a dummy key. Review: 2 findings, both fixed. Not verified here: any run against a working model; the first one was in T-005 |
| T-003 Screenshot input and a label for every source | Claude Code, Opus 5.5 | `pages/Index.ets`, `components/CaptureRow.ets`, strings | [T-003](orchestration/reports/T-003.md) | [#22], then [#28] | Build, lint, 128 unit tests, none new; on the Pura 70 a screenshot was saved by hand and was still listed after a restart. Review on [#22]: no findings. [#22] was merged into the T-004 branch after that branch had landed, so the same commits went to `main` as [#28], which has no review |
| T-004 Demo mode and rarity in the digest | Claude Code, Opus 5.5 | `pages/DigestPage.ets`, `pages/Index.ets`, `components/DemoLabels.ets`, `DemoChip.ets`, `CaptureRow.ets`, `DigestRow.ets`, strings and colours, 12 unit tests | [T-004](orchestration/reports/T-004.md) | [#21] | Build, lint, 131 unit tests; the demo path on the emulator and on the Pura 70, driven by the agent. Review: 1 finding, fixed; the fix was checked by unit tests and the build only. Not verified: the demo script from start to end, which needs a working model |
| T-005 Hidden demo setup for the model key | Claude Code, Opus 5.5 | `pages/DemoSetupPage.ets`, `pages/DigestPage.ets`, `pages/Index.ets`, `components/DigestFormat.ets`, strings, 5 unit tests | [T-005](orchestration/reports/T-005.md) | [#30] | Build, lint, 183 unit tests; the setup path on the emulator, driven by the agent. On the Pura 70 with a real OpenAI key: after two runs that failed because of the key, two items were understood, and an accepted suggestion became a calendar event (by hand). Review: 1 finding, fixed |
| T-100 Extraction fixtures and answer validation | Claude Code, Opus 5.5 | `services/understanding/AnswerParser.ets`, `ExtractionError.ets`, `services/ClaudeExtractor.ets`, 20 unit tests | [T-100](orchestration/reports/T-100.md) | [#17] | 43 unit tests; the tests were shown to fail when a rule is removed; the reviewer built the branch and ran the tests. Review: no findings. No run against a model |
| T-101 Recognise the kinds of findings in photos and screenshots | Claude Code, Opus 5.5 | Prompt and schema of the extractor, kind check in the parser, 6 new fixtures and 5 changed | [T-101](orchestration/reports/T-101.md) | [#18] | 119 unit tests after merging `main`; launch on the emulator. Review: 1 finding, still open; merged while the review asked for changes. No run against a model |
| T-102 Fixture texts and expected results | Claude Code, Fable 5.2 | 18 fixtures and a README in `entry/src/test/understanding/fixtures/` | [T-102](orchestration/reports/T-102.md) | [#5] | A local script over every file; no build needed. Review: 1 finding, fixed |
| T-106 Extractor for the OpenAI model | Claude Code, Opus 5.5 | `services/understanding/OpenAiExtractor.ets`, `OpenAiProtocol.ets`, `OneRetry.ets`, `ExtractionPrompt.ets`, `services/ClaudeExtractor.ets`, 26 unit tests | [T-106](orchestration/reports/T-106.md) | [#29] | Build, 178 unit tests, by the author and by the reviewer; the tests were shown to fail when a rule is removed. Review: 2 findings, both fixed. The digest has used the extractor since T-005. The fixtures have not been sent to the real service (T-104) |
| T-200 Device checks left open by merged tasks | Claude Code, Opus 5.5 | Device results written into reports T-001, T-201 and T-202, and report T-200 | [T-200](orchestration/reports/T-200.md) | [#23] | On the Pura 70, by the agent and by hand: four checks passed, two are recorded as not run. Review: 1 finding, fixed |
| T-201 Notify when the digest is ready | Claude Code, Fable 5.2 | `services/actions/DigestNotifier.ets`, `DigestNotice.ets`, 15 unit tests | [T-201](orchestration/reports/T-201.md) | [#10] | Build, 23 unit tests; eight device-check steps on the emulator, seven by the agent and one by hand. Review: 1 finding, fixed. All nine steps passed on the Pura 70 later, in T-200 |
| T-202 Mock user history and rarity scoring | Claude Code, Fable 5.2 | `data/DemoHistory.ets`, `services/actions/Rarity.ets`, `data/CaptureValidation.ets`, `data/CaptureStore.ets`, 40 unit tests | [T-202](orchestration/reports/T-202.md) | [#14] | Build, 63 unit tests; eight steps through the real inbox file on the emulator. Review: 1 finding, fixed. The Pura 70 check passed later, in T-200 |
| T-203 Simulated call and message source | Claude Code, Fable 5.2 | `services/actions/SimulatedContacts.ets`, `FollowUp.ets`, `Rarity.ets`, 22 unit tests | [T-203](orchestration/reports/T-203.md) | [#15] | Build, 85 unit tests; not run on a device or emulator, as the task asks. Review: approved, no findings |
| T-204 Never lose an inbox that cannot be read | Claude Code, Fable 5.2 | `data/InboxRecovery.ets`, `data/CaptureStore.ets`, 21 unit tests | [T-204](orchestration/reports/T-204.md) | [#20] | Build, 140 unit tests; 13 steps with real files in the sandbox on the emulator. Review: approved with 1 finding on test coverage, still open. Open: the case where the file cannot be renamed is covered by unit tests only; the Pura 70 check is recorded as not run in T-200 |
| T-300 Unit test harness | Claude Code, Fable 5.2 | `scripts/unit-test.mjs` and its checks, `entry/src/test/` layout, 8 unit tests, the "Unit tests" section of `AGENTS.md` | [T-300](orchestration/reports/T-300.md) | [#9] | Build; 8 unit tests in six time zones; 22 checks of the script itself. Review: 3 findings, all fixed. Not run on Windows or Linux |
| T-301 README skeleton and platform feedback log | Claude Code, Fable 5.2 | `README.md` | [T-301](orchestration/reports/T-301.md) | [#8] | Review only; the owner has no toolchain. Review: 2 findings, both fixed. The steps were first followed from a clean clone later, in T-304 |
| T-302 Extend the contracts for the four features | Claude Code, Opus 5.5 | `model/Capture.ets`, `orchestration/CONTRACTS.md` | [T-302](orchestration/reports/T-302.md) | [#12], after [#11] was closed | The first pull request was closed after a review asked for changes; the second was approved after the reviewer built it. No findings in the change itself |
| T-303 Demo script and hackathon brief | Claude Code, Fable 5.2 | `docs/demo-script.md`, `HACKATHON_BRIEF.md` | [T-303](orchestration/reports/T-303.md) | [#7] | Review only. Review: 2 findings, both fixed. Nothing was rehearsed |
| T-304 Follow the README from a clean clone | Claude Code, Opus 5.5 | `README.md`: the four open items, a Test section, clearer steps | [T-304](orchestration/reports/T-304.md) | [#25] | The steps were followed on a clean clone on macOS: build, 140 unit tests, install and launch on the emulator, and the signing step by the owner in DevEco Studio. The reviewer repeated the build and the tests. Review: approved with 1 finding, still open |
| T-305 Bring `AI_WORKFLOW.md` and the platform feedback up to date | Claude Code, Fable 5.2 | This file; the platform feedback, the model and the key in `README.md`; one checklist item in `docs/demo-script.md` | [T-305](orchestration/reports/T-305.md) | [#27], then [#31] | Review only; no build needed. Review on [#27] by a teammate: 1 finding, fixed, then approved. [#27] was merged while the second round of review subagents was running; what that round found is corrected in [#31], which was in review when this was written |
| T-307 Extractor interface and the OpenAI key in the contracts | Claude Code, Opus 5.5 | `model/Extractor.ets`, `data/Settings.ets`, `services/DigestService.ets`, `orchestration/CONTRACTS.md`, two lines in `services/ClaudeExtractor.ets` | [T-307](orchestration/reports/T-307.md) | [#24] | Build and 140 unit tests, by the author and again by the reviewer; no device check, nothing on screen changes. Review: approved, no findings |

### Orchestrator work between tasks

| Tool/model | Request | Generated or changed | Human review and validation |
| --- | --- | --- | --- |
| Claude Code, Fable 5.2 (orchestrator) | Checkpoints and re-planning | `orchestration/checkpoints/CP-01.md` ([#3]), assignment by capability ([#4]), `CP-02.md` with the next set of tasks and the task archive ([#13]), the model decision ([#19]), the hidden demo setup for the model key ([#26]) | Decisions taken by the team. [#3] and [#4] each have one comment from the author's account, posted after the merge; the one on [#4] is a finding and is still open. [#13], [#19] and [#26] have no review |

T-105 (host a small open model) was dropped before any work was done, so it has no line.

## Workflow

### Ideation and architecture

Ideas came from the team. The orchestrator agent checked each against the HarmonyOS documentation and, where possible, the real phone, and reported what an ordinary app can and cannot do. Several ideas were dropped on that evidence (cross-device features, reading the gallery, changing the ringer mode). The team chose the idea and the scope.

### Implementation

One orchestrator agent plans and reviews; it does not write feature code. Each teammate runs a worker agent on one task file at a time, on its own branch, inside the paths its track owns. Every task ends with a report and a pull request. The full agreement is in `orchestration/README.md`.

Tasks are assigned by what each person can run: one teammate has the phone, two can build
and run the emulator, one has no toolchain and takes fixtures, documents and review. Twelve
of the first thirteen tasks were merged by checkpoint CP-02; the thirteenth, T-200, collects
the device checks the others left open. It and eight tasks of the second set (T-003,
T-004, T-005, T-106, T-204, T-304, T-305 and T-307) have been merged since.

Six pull requests were built on a branch that was not merged yet: [#2] on the branch of
[#1], [#10] on [#9], [#15] on [#14], [#18] on [#17], [#22] on [#21] and [#27] on [#25].
[#2] was merged into the branch of [#1] before that landed and reached `main` with it. The
other five needed the first pull request to be merged first. That happened for [#15],
[#18] and [#27]. [#10] was merged before [#9], so T-300 reached
`main` inside the pull request of T-201 and [#9] was empty when it was merged. [#22] was
merged into the branch it was built on after that branch had already landed, so its
commits had to go to `main` again as [#28].

### Testing and debugging

- Every push requires a passing `devecocli build`. Four tasks were written on a machine
  where `devecocli` was not installed yet (T-100, T-101, T-302, T-307). For T-100, T-101
  and T-307 the author built with `hvigorw assembleHap` from DevEco Studio instead, and for
  all four the reviewer ran `devecocli build`. On T-307 the author ran it too once it was
  installed.
- Local unit tests run with `node scripts/unit-test.mjs`, without a device. The last task
  with code that was merged, T-005, ran 183 tests, all passing ([#30]). They cover plain logic only, so the
  services whose rules are tested keep those rules in a file that imports no Kit.
- Each report states what was checked on the phone, on the emulator, or by building only,
  and what was not checked. Task T-200 then ran the open device checks on the Pura 70 and
  wrote each result into the report of the task that had left it open.
- Agents drove the emulator themselves for short, fixed paths (`devecocli ui`, `hdc`,
  `uitest`) and read the result from the UI tree. In T-004, T-005 and T-200 the agent did the same
  on the phone. The photo and screenshot paths (T-001, T-003) and the switches in the
  system settings (T-200), the long press that opens the setup screen and the calendar
  event (T-005) were checked by hand. No agent judged how a screen looks.

### Review

The numbers below are counted from the pull requests: from the reviews, the review
comments and the plain comments on each. A finding is a point a reviewer raised that asks
for a change to the code, the data or a document in that pull request. Requests for
missing evidence are listed separately and are not counted. The table has every merged
pull request that has a review or a review comment in any of these forms.

| Pull request | Content | Findings | Fixed before the merge | Not fixed before the merge | Review posted from |
| --- | --- | --- | --- | --- | --- |
| [#1] | first non-UI slice | 10 | 8 | 2 | two other teammates' accounts |
| [#2] | orchestration setup | 0 | 0 | 0 | the author's account, after the merge |
| [#3] | checkpoint CP-01 | 0 | 0 | 0 | the author's account, after the merge |
| [#4] | assignment by capability | 1 | 0 | 1 | the author's account, after the merge |
| [#5] | T-102 | 1 | 1 | 0 | the author's account |
| [#6] | T-001 | 3 | 2 | 1 | the author's account |
| [#7] | T-303 | 2 | 2 | 0 | the author's account |
| [#8] | T-301 | 2 | 2 | 0 | the author's account |
| [#9] | T-300 | 3 | 3 | 0 | the author's account (2 findings) and another teammate's (1) |
| [#10] | T-201 | 1 | 1 | 0 | another teammate's account; the two requests below came from the author's |
| [#12] | T-302 | 0 | 0 | 0 | another teammate's account |
| [#14] | T-202 | 1 | 1 | 0 | another teammate's account |
| [#15] | T-203 | 0 | 0 | 0 | another teammate's account |
| [#16] | T-002 | 2 | 2 | 0 | another teammate's account |
| [#17] | T-100 | 0 | 0 | 0 | another teammate's account |
| [#18] | T-101 | 1 | 0 | 1 | another teammate's account |
| [#20] | T-204 | 1 | 0 | 1 | another teammate's account |
| [#21] | T-004 | 1 | 1 | 0 | another teammate's account |
| [#22] | T-003 | 0 | 0 | 0 | another teammate's account |
| [#23] | T-200 | 1 | 1 | 0 | another teammate's account |
| [#24] | T-307 | 0 | 0 | 0 | another teammate's account |
| [#25] | T-304 | 1 | 0 | 1 | another teammate's account |
| [#27] | T-305 | 1 | 1 | 0 | another teammate's account |
| [#29] | T-106 | 2 | 2 | 0 | another teammate's account |
| [#30] | T-005 | 1 | 1 | 0 | another teammate's account |
| Total | | 35 | 28 | 7 | |

What the numbers say:

- Review raised 35 findings in 25 merged pull requests. 28 were fixed before the merge.
- A build shows none of them: they are errors in logic, in data or in what a document
  claims. Every finding on code was raised on a branch that built.
- 21 of the 35 are on [#1], [#9], [#10], [#14], [#16], [#18], [#21] and [#29]. There the
  reviewers ran the logic outside the platform (under Node.js, with the platform calls
  replaced by stubs, or by calling the code under review directly) and reproduced most
  findings before writing them. The findings on documents and test data came from comparing
  the text with the code, with a tool's reference, with another document or with the
  state of `main`.
- By kind, as grouped for this document: saved data lost or unreadable (4), dates and
  times (4), a state or status handled wrongly (8), a document, a text on screen or test data that was
  wrong or incomplete (10), a test that could pass without testing what it is for (3), and six
  others: the API key included in a backup, image resources not released, an environment
  setting ignored, unused code, an answer check that was too loose, and a retry that could
  not help.
- Seven pull requests had no findings ([#2], [#3], [#12], [#15], [#17], [#22], [#24]). On
  [#12] and [#17] the reviewer ran `devecocli build`, which the author did not have. On
  [#24] the author and the reviewer both ran it.

The seven findings that were not fixed before the merge (the one on [#4] was posted
after it):

| From | Finding | State |
| --- | --- | --- |
| [#4] | The task file of T-102 limits its paths to JSON files and then asks for a README in the same folder; the README should be listed | Open, no task. Posted after the merge. T-102 is done and its file is archived as it was |
| [#1] | When a stored suggestion is unreadable, the capture is set back to `new` even if the user had already accepted or dismissed it, so an added event can be offered again | Open, no task. Posted 20 seconds before the merge. The code is now in `data/CaptureValidation.ets` |
| [#1] | A stored capture that is `digested` but has no suggestion stays that way and is never looked at again | Open, no task. Same comment as above |
| [#6] | An inbox file that cannot be read is treated as empty, and the next save replaces it | Fixed afterwards by task T-204, merged as [#20] |
| [#18] | The answer parser accepts an answer with a field the schema does not allow | Open, no task. The pull request was merged nine minutes after the review asked for changes |
| [#20] | The test for a file that cannot be set aside checks the recovery state, not the save, so it would still pass if the guard in `save()` were removed | Open, no task. The review approved and called it non-blocking |
| [#25] | The README's commands for a new machine end after the install and the version check and do not lead to the organisers' setup prompt, which applies the patches the build was tested with | Open, no task. The review approved and called it non-blocking |

A comment by the author of [#1], posted after the merge, repeats the finding on [#6]; it
is counted once, under [#6].

Other requests, not counted above because they ask for evidence or for a change outside
the pull request's files: on [#6] the reviewer asked for the photo path to
be checked on the Pura 70 (done by hand; the restart was checked later, in T-200) and for
an unverified item to be unticked in the description (it is still ticked); on [#10] for
the device check to be written down and for the dependency on T-300 to be recorded in the task file and the
description (both
done; the Pura 70 run was done later, in T-200). [#11] is not in the table because it was
closed, not merged: its review asked for a build result, a filled-in description and a
note on what has to be merged first. The description and the note came with [#12]; the
build result came from the reviewer of [#12].

Where review fell short of the working agreement, which asks for a second teammate before
a merge: the reviews on [#5], [#6], [#7] and [#8] were posted from the author's own
account, and [#18] was merged while changes were requested. Of the orchestrator's own
pull requests, [#2], [#3] and [#4] have only a comment from the author's account, posted
after the merge, and [#13], [#19] and [#26] have no review. [#28] has none either; it
carries the commits reviewed on [#22]. Checkpoint CP-02 records the first two points as
drift.

## Unsuccessful approaches

- Phone and watch ideas: the watch was only available at the organisers' desk, Wear Engine approval takes one to two weeks, and distributed APIs need a shared account. Dropped.
- System agent reminders: closed to ordinary apps on phones. Replaced by calendar events.
- On-device entity extraction (Natural Language Kit): missed the date and the place in English text. Replaced by a cloud model.
- The Anthropic API as the cloud model: the first extractor was written for it ([#1]), but the team decided not to test or demo with it, so it was never run with a real key (report T-002). Its extractor is still in the code; nothing uses it since [#30].
- A small open model hosted by the team (task T-105): planned at checkpoint CP-02 to keep saved text away from a third party, then dropped before any work was done. It would have meant running a server that has to be reachable from the phone during the demo. The team chose an OpenAI model with an API key instead (`docs/DECISIONS.md`).
- Narrowing a type as the only guard: T-302 narrowed the kinds of a suggestion in the model, but stored data and model answers are JSON cast to that type, so old values still arrived at runtime. The reader (T-202) and the parser (T-101) had to check the values themselves.
- Trusting the exit code of the test run: `hvigorw test` exits with 0 when a test fails. The first version of the wrapper script also passed a run in which every test was ignored (found in review on [#9]).
- The first pull request for T-302 ([#11]) was opened without a build result and with an empty description. It was closed and replaced by [#12].
- A key field in the normal flow: T-002 put the API key at the top of the digest page. The team then decided that the key belongs on a hidden "Demo setup" screen, because the model stands in for one inside the OS and a key field in the main flow contradicts that; T-005 moved it. Building the key into the package and a proxy server were rejected: the first would leak the key in the submitted `.hap`, the second could not be run and protected in the time left (`docs/DECISIONS.md`).
- Pasting the key on the phone: the first two runs against the real model failed because of the key, not the code. The phone's keyboard had added spaces and changed letters while the key was pasted, and the service answered a bare "400 Bad Request". The setup screen now strips spaces and refuses a key with characters no key has (report T-005).

## Known limitations

- A real model has answered the app in one session only: on the Pura 70 with a real OpenAI key, two items were understood and an accepted suggestion became a calendar event (report T-005). The fixtures have not been sent to the model; that is task T-104.
- The first extractor, for the Anthropic API, is still in the code and unused. Whether it is removed is the team's decision.
- The package contains no API key. Whoever runs the app has to enter their own OpenAI key once, on the hidden "Demo setup" screen, before the digest understands anything.
- The fixtures are hand-written imitations of recognition output. None came from the recogniser on the phone.
- Text recognition does not run on the emulator, so the photo and screenshot path needs the phone.
- The mock user's history, the call and message source and the overnight trigger are simulated.
- Report T-200 records two device checks on the Pura 70 as not run. The digest with a working model was run later, in T-005. Setting aside an inbox file that cannot be read has not been run on the phone.
- Six review findings are open on `main` without a task; see "Review".
- Local unit tests cover plain logic only. Code that calls a Kit is checked on a device, and a file that nothing imports is not even compiled by the build.
- The unit-test script has run on macOS only (report T-300).
- The README's build, sign and install steps have been followed from a clean clone on macOS with the emulator only, not on Windows or Linux and not with the phone (report T-304).
- Some reviews were posted from the author's own account; see "Review".

## Lessons learned

- A passing build is weak evidence. The build skips files that nothing imports, and the test command exits with 0 when a test fails (reports T-201 and T-300).
- Review that reproduces the failure finds what building does not: 35 findings in 25 pull requests, none of them shown by the build.
- A finding that is not fixed before the merge is lost unless it becomes a task. Of the seven, one became a task and was fixed; the other six have none.
- Keep the rules of a service in a file that imports no Kit. That made 183 local unit tests possible without a device.
- A contract in types does not hold at a JSON boundary. Validate stored data and model answers against the same exported lists.
- Reports that say plainly what was not checked made the open device work visible. One task then ran those checks on the phone and wrote the results back into the reports.
- A task file has to list every path the work needs. T-300 needed `scripts/` and `AGENTS.md`, which checkpoint CP-02 accepted afterwards; T-307 needed two lines in another track's file, which the owner approved; and the file of T-102 allowed JSON files only and asked for a README.
- One task, one branch and path ownership let four agents work at once without conflicts. Work built on an unmerged branch has to be merged in order; of six such pull requests, two were not.
- Check an idea against the platform before building on it. The probe app on the phone showed that agent reminders are closed to ordinary apps and that on-device entity extraction misses dates, before any feature depended on either.
- Decide the model before building around it. The extractor was written for one provider, and the product is now on its third plan for the model.

## AI feature disclosure

AI is part of the product: a cloud model turns the text a person saved into a suggestion.

- Model or service:
  - An OpenAI model, `gpt-6-luna` with low reasoning effort, called over HTTPS through the Responses API with an API key (`services/understanding/OpenAiExtractor.ets`). OpenAI is a third party. The provider was decided on 2026-11-28 (`docs/DECISIONS.md`). The model was chosen in task T-106 and is not in the decisions log yet.
  - The digest has used this extractor since task T-005 ([#30]). Before that it was built with the first extractor, `services/ClaudeExtractor.ets`, for the Anthropic Messages API. That one was never run with a real key. It is still in the code and nothing uses it.
  - The cloud model stands in for a model that would live in the OS, and the app presents it that way: the digest page and the "Demo setup" screen both say that the system model is simulated by an OpenAI model in the cloud.
  - Text recognition is not part of this: it runs on the phone (Core Vision Kit).
- Inference flow: hybrid.
  - On the phone: text is recognised in a photo or screenshot, or typed as a note.
  - Remote: when the user starts the night run, one request is sent per saved item, and a second one with the same content when the first fails in a way that may pass (see "Failure and fallback behavior"). It holds the instructions, the item's text (cut to 6,000 characters), the day the text was saved and the current day. The answer is JSON that follows a fixed schema: kind, title, start, end, location, summary, actionable, confidence. The request asks for strict adherence to that schema.
  - On the phone again: the answer is validated, the suggestion is scored for rarity by plain rules without a model, and an accepted suggestion becomes a calendar event.
  - The simulated calls and messages and the mock history are built in already understood, so the night run does not send them to the model.
- Data handling and privacy:
  - Only text leaves the phone: the text recognised in a photo or screenshot, or a note as typed, with the two dates above. Images stay on the phone. The request body holds no capture id and no device data; a unit test pins its top-level fields.
  - The text goes to OpenAI, a third party. The app does not control what OpenAI keeps; that follows OpenAI's terms for its API. The request sets `store: false`, which asks OpenAI not to keep the response for later retrieval.
  - The app says this where it happens: under the night-run button on the digest page and on the "Demo setup" screen. Both name note text and recognised text, the two dates, and that images stay on the phone.
  - Nothing is sent in the background. A request is made only when the user starts the night run or retries an item.
  - **Exception on the emulator (T-111, 2026-11-29):** the emulator has no on-device text recognition, so each new gallery image is sent to the same OpenAI model, scaled to at most 1280 px, to read its text. This request happens when the image arrives, not at night. The emulator's screens say so, and the capture is labelled as simulated recognition. On the phone nothing changes: images stay on the phone.
  - The API key belongs to whoever runs the app. It is entered once on the hidden "Demo setup" screen, which opens when the "Morning digest" title is held for 1.5 seconds. It is stored in device preferences, left out of the app's backup, and sent only to OpenAI, to authenticate the requests. After saving, only its last four characters are shown. It is not in the repository or in the package. The key of the earlier provider had its own entry, which is no longer read.
  - The app keeps the saved texts and suggestions in one file in its own sandbox.
  - Text inside a saved item is treated as data. The instructions tell the model not to follow anything written in it, and a fixture covers a text that tries.
- Failure and fallback behavior:
  - No key: the night run and Retry do not start. The page says that the demo is not set up and names the "Demo setup" screen.
  - A key with characters no key has is refused when it is saved, and nothing is stored. Spaces, line breaks and invisible characters are removed first.
  - A rejected key (401) gives a message that names the "Demo setup" screen and is not retried. A rate limit, a server error and a network error, which includes a timeout (15 seconds to connect, 60 seconds to answer), each give a message that can be shown and are retried once. A rate-limit answer that says the account has no credit or quota left is not retried and says so. Any other error answer is shown with the service's own message and is not retried.
  - An answer that is not JSON, does not match the schema, is cut off or does not have the status "completed" never becomes a suggestion. The request is sent once more first; if that fails too, the item is marked as not understood with the reason. A refusal, or an answer stopped by the content filter, is final and is not sent again in the same run.
  - A date that does not exist is dropped, and so is an end that is not after the start. A suggestion counts as actionable only when its start is a real date in the future, and text without a clear kind is never actionable. Only an actionable suggestion with a start can go into the calendar. The date is compared with the time of the run and is not checked again when the user accepts later.
  - One failed item does not stop the run. It stays in the inbox with its error, can be retried from its row, and is tried again in the next run.
  - Offline: every request fails with a network error and every item stays in the inbox. Text recognition still works. There is no offline substitute for the model.
  - Latency: items are sent one at a time, and the page shows how many are done. The time per item has not been measured.
  - Known gap: the answer check accepts an answer with a field the schema does not allow (open finding from [#18]). The request's strict mode is the only guard against that.
- Evaluation:
  - 24 fixtures in `entry/src/test/understanding/fixtures/`: English and German posters, a product label, an advertisement, social media posts, notes with relative dates and without dates, recognition errors, an instruction aimed at the model, empty text, past events, missed calls and unanswered messages. Every kind has at least two.
  - Unit tests run the answer parser on a correct answer for every fixture and on wrong ones: missing fields, wrong types, impossible dates, a past date called actionable, a refusal, a cut-off answer. The OpenAI extractor's request, answer handling, failures and retry have 26 tests without a network call. The tests were checked by removing a rule and seeing them fail (reports T-100, T-101, T-106).
  - One session against the real service, on the Pura 70 with a real OpenAI key (report T-005). Two runs failed because of the key: one pasted key had been changed by the keyboard, one typed key had a typo. With the correct key, a retried item of unreadable text became a suggestion of kind "other", the night run then reported two items understood with no failed request, and accepting a dated suggestion put an event into the system calendar.
  - Not done yet: no fixture has been sent to the real model. Task T-104 sends them with the request the app builds and reports the matches per fixture and the latency. How well the model reads German posters is unknown until then.
  - Known model limitation that led here: the on-device Natural Language Kit missed the date and the place in English text.

[#1]: https://github.com/Vladis1uV/hackaTUM26/pull/1
[#2]: https://github.com/Vladis1uV/hackaTUM26/pull/2
[#3]: https://github.com/Vladis1uV/hackaTUM26/pull/3
[#4]: https://github.com/Vladis1uV/hackaTUM26/pull/4
[#5]: https://github.com/Vladis1uV/hackaTUM26/pull/5
[#6]: https://github.com/Vladis1uV/hackaTUM26/pull/6
[#7]: https://github.com/Vladis1uV/hackaTUM26/pull/7
[#8]: https://github.com/Vladis1uV/hackaTUM26/pull/8
[#9]: https://github.com/Vladis1uV/hackaTUM26/pull/9
[#10]: https://github.com/Vladis1uV/hackaTUM26/pull/10
[#11]: https://github.com/Vladis1uV/hackaTUM26/pull/11
[#12]: https://github.com/Vladis1uV/hackaTUM26/pull/12
[#13]: https://github.com/Vladis1uV/hackaTUM26/pull/13
[#14]: https://github.com/Vladis1uV/hackaTUM26/pull/14
[#15]: https://github.com/Vladis1uV/hackaTUM26/pull/15
[#16]: https://github.com/Vladis1uV/hackaTUM26/pull/16
[#17]: https://github.com/Vladis1uV/hackaTUM26/pull/17
[#18]: https://github.com/Vladis1uV/hackaTUM26/pull/18
[#19]: https://github.com/Vladis1uV/hackaTUM26/pull/19
[#20]: https://github.com/Vladis1uV/hackaTUM26/pull/20
[#21]: https://github.com/Vladis1uV/hackaTUM26/pull/21
[#22]: https://github.com/Vladis1uV/hackaTUM26/pull/22
[#23]: https://github.com/Vladis1uV/hackaTUM26/pull/23
[#24]: https://github.com/Vladis1uV/hackaTUM26/pull/24
[#25]: https://github.com/Vladis1uV/hackaTUM26/pull/25
[#26]: https://github.com/Vladis1uV/hackaTUM26/pull/26
[#27]: https://github.com/Vladis1uV/hackaTUM26/pull/27
[#28]: https://github.com/Vladis1uV/hackaTUM26/pull/28
[#29]: https://github.com/Vladis1uV/hackaTUM26/pull/29
[#30]: https://github.com/Vladis1uV/hackaTUM26/pull/30
[#31]: https://github.com/Vladis1uV/hackaTUM26/pull/31
