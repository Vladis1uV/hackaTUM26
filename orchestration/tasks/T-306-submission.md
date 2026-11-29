# T-306 Submission package

- Track: conductor
- Owner: @Vladis1uV
- Status: blocked by T-308
- Depends on: T-600 to T-606, T-308.

## Goal
Everything the organisers require exists and was produced from `main`.

## Paths
`/README.md`, `/docs/`, release artefacts.

## Acceptance
- [ ] Feature freeze is declared in a checkpoint; after it only fixes for the demo flow are merged.
- [ ] The system-signed `.hap` is built from a clean checkout of `main` with `scripts/system-run.mjs` and attached where the README says, with the one-line note that it installs on the DevEco emulator only.
- [ ] The demo is recorded on the emulator following `docs/demo-script.md`, with simulated parts labelled on screen and in the narration. Before recording: the key is entered in Demo setup; the demo month and demo calls are loaded.
- [ ] The README is true for the final `main`.
- [ ] No signing material, key or personal data is in the repository history.
- [ ] The submitted `.hap` contains no API key: installed fresh, the night run reports that the demo is not set up.
- [ ] The real-device question is settled with the organisers before the deadline (CP-05, Risk 1), and the answer is recorded in `docs/DECISIONS.md`.
- [ ] Checked on: emulator.

## Out of scope
New features.

## Pointers
Required deliverables in the organisers' challenge statement. Checkpoint CP-05.
