# T-003 Screenshot input and a label for every source

- Track: ui
- Owner: @Vladis1uV
- Status: blocked by T-204
- Depends on: T-204

## Goal
The user can save a screenshot as a screenshot, and every capture in the list shows what
kind of source it came from.

## Paths
`entry/src/main/ets/pages/`, `entry/src/main/ets/components/`, `entry/src/main/resources/` (not `profile/`).

## Acceptance
- [ ] A separate action picks a screenshot and stores it with `source: 'screenshot'`.
- [ ] `CaptureRow` has a label for each `CaptureSource`; nothing falls back to "note".
- [ ] A screenshot capture is still listed after closing and reopening the app.
- [ ] `devecocli build` passes.
- [ ] Checked on: device.

## Out of scope
Receiving images through the system share sheet (open decision in the spec), the digest.

## Pointers
Report T-302, "Needs from others"; `CAPTURE_SOURCES` in the model.
