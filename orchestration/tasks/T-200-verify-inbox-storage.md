# T-200 Verify inbox storage on the device

- Track: actions (device verification, done by the phone holder)
- Owner: @Vladis1uV
- Status: ready
- Depends on: T-001 for a screen to drive it, or a temporary test entry

## Goal
Confirm on the phone that saving the inbox replaces the previous file safely, and close the
open review thread on PR #1.

## Paths
`entry/src/main/ets/data/`, `entry/src/test/actions/`.

## Acceptance
- [ ] On the device: a second `save()` replaces the first file's content (rename over an existing file works).
- [ ] A simulated failed write leaves the previous inbox readable.
- [ ] A corrupt `captures.json` gives an empty inbox, not a crash.
- [ ] The result is written to `PLATFORM_FACTS.md` through the report (the conductor adds the line).
- [ ] `devecocli build` passes.
- [ ] Checked on: device.

## Out of scope
Changing the storage format or moving to a database.

## Pointers
PR #1 review thread on `CaptureStore.ets`; `CaptureStore` promise in `CONTRACTS.md`.
