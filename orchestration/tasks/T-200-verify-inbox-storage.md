# T-200 Verify inbox storage on the device

- Track: actions (device verification, done by the phone holder)
- Owner: @Vladis1uV
- Status: blocked by T-204
- Depends on: T-001 (done), T-204

## Goal
Confirm on the phone that saving the inbox replaces the previous file safely, and close the
open review thread on PR #1.

## Paths
`entry/src/main/ets/data/`, `entry/src/test/actions/`.

## Acceptance
- [ ] On the device: a second `save()` replaces the first file's content (rename over an existing file works).
- [ ] A simulated failed write leaves the previous inbox readable.
- [ ] A corrupt `captures.json` gives an empty inbox, not a crash, and after T-204 the unreadable file is set aside rather than overwritten.
- [ ] A photo capture is still listed after closing and reopening the app (left open by T-001).
- [ ] The device-check table in report T-201 is run on the Pura 70 and the results are written into that report.
- [ ] The result is written to `PLATFORM_FACTS.md` through the report (the conductor adds the line).
- [ ] `devecocli build` passes.
- [ ] Checked on: device.

## Out of scope
Changing the storage format or moving to a database.

## Pointers
PR #1 review thread on `CaptureStore.ets`; `CaptureStore` promise in `CONTRACTS.md`.
