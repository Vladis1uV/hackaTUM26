# T-001 Today screen: save a photo or a note

- Track: ui
- Owner: @Vladis1uV
- Status: ready
- Depends on: none

## Goal
The user can save a photo (text is recognised on the device) or a typed note, and sees the
list of what was saved today, kept across app restarts.

## Paths
`entry/src/main/ets/pages/`, `entry/src/main/ets/components/`, `entry/src/main/resources/` (not `profile/`).

## Acceptance
- [ ] Picking a photo through the system photo picker stores a capture with the recognised text.
- [ ] Typing a note stores a capture.
- [ ] The list survives closing and reopening the app.
- [ ] When text recognition is not supported (emulator) or finds no text, the user sees a clear message and nothing is stored.
- [ ] `devecocli build` passes.
- [ ] Checked on: device for the photo path, emulator for the note path.

## Out of scope
Running the digest, calling the model, calendar, settings, visual polish.

## Pointers
`OcrService`, `CaptureStore` and `Capture` in `CONTRACTS.md`. Use the services as they are.
