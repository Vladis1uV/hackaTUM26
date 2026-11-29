# T-306 Submission package

- Track: conductor
- Owner: @Vladis1uV
- Status: blocked by T-104, T-006, T-308
- Depends on: T-104, T-006, T-308. T-107 goes in only if it is merged before the freeze. If the redesign is not working on the phone at the cut-off the team sets, the submission is the digest flow of `895bb83` (see CP-03).

## Goal
Everything the organisers require exists and was produced from `main`.

## Paths
`/README.md`, `/docs/`, release artefacts.

## Acceptance
- [ ] Feature freeze is declared in a checkpoint; after it only fixes for the demo flow are merged.
- [ ] A signed `.hap` is built from a clean checkout of `main` and attached where the README says.
- [ ] The demo is recorded on the phone following `docs/demo-script.md`, with simulated parts labelled on screen and in the narration. Before recording: the key is entered on the Demo setup screen, and the notification category switched off during T-200 is on again.
- [ ] The README is true for the final `main`: what runs on the emulator, what needs the phone, what is simulated.
- [ ] No signing material, key or personal data is in the repository history.
- [ ] The submitted `.hap` contains no API key: installed fresh, the night run reports that the demo is not set up.
- [ ] Checked on: device.

## Out of scope
New features.

## Pointers
Required deliverables in the organisers' challenge statement. Checkpoint CP-03 for the open decision on what judges see without a key.
