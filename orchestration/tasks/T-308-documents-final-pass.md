# T-308 README, workflow log and demo script for the CP-05 scope

- Track: conductor
- Owner: @Vladis1uV
- Status: in progress (README, brief, demo script and AI_WORKFLOW brought to `main` after PR #66)
- Depends on: T-606 (the documents describe what is submitted).

## Goal
The README, `AI_WORKFLOW.md` and the demo script describe `main` after CP-05: three features,
the night run against a 30-day history, the widget, the emulator-only system build, and what
is simulated.

## Paths
`/README.md`, `/AI_WORKFLOW.md`, `/docs/demo-script.md`, `/docs/build-system-app.md`.

## Acceptance
- [ ] The README describes the idea (a small model in the OS notices what is unusual for this person), the three features and the widget, as in `orchestration/SPEC.md`. No word about notes, plans, morning lists, the digest, the phone build or the Anthropic API is left.
- [ ] Data handling is stated as the code does it: on the emulator, gallery images go to OpenAI to read their text; at night the day's texts and calls and the 30-day history of texts and call counts go to OpenAI; the key is stored on the device only.
- [ ] The real / simulated table matches SPEC: the demo calls are written into the real call log by our Demo setup; the month of texts is a mock; the OpenAI model stands in for a system model.
- [ ] How to run: the system build with `scripts/system-run.mjs` on the emulator, then Demo setup (its gesture named), the demo month and calls, two images into the gallery, Run night now, the widget. Why there is no phone build: a system app installs only on the emulator.
- [ ] `docs/demo-script.md` follows the SPEC demo scenario and is walked through once on the emulator.
- [ ] `AI_WORKFLOW.md`: the work log has CP-04 and CP-05 and the tasks since; the disclosure is updated.
- [ ] The commands for a new machine lead to the organisers' setup prompt, which patches `devecocli` (review finding from #25).
- [ ] Checked on: emulator walk-through of the demo script.

## Out of scope
Code changes.

## Pointers
`orchestration/checkpoints/CP-05.md`, `orchestration/SPEC.md`, the reports of T-600 to T-606.
