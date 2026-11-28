# T-204 Never lose an inbox that cannot be read

- Track: actions
- Owner: @TalaMoana
- Status: to do
- Depends on: none

## Goal
A file that exists but cannot be read is set aside instead of being overwritten by the
next save.

## Paths
`entry/src/main/ets/data/`, `entry/src/test/actions/`.

## Acceptance
- [ ] When `captures.json` exists but cannot be read or parsed, `load()` still returns an empty inbox and does not throw, and the file is renamed aside (`captures.json.corrupt-<time>`) so the next `save()` cannot replace it.
- [ ] A missing file and an empty file are not treated as corrupt.
- [ ] A file that parses but holds some unusable entries keeps the usable ones, as today.
- [ ] The rule that decides this is covered by unit tests without Kit calls.
- [ ] `devecocli build` and `node scripts/unit-test.mjs` pass.
- [ ] Checked on: build, tests and the emulator; the Pura 70 check is part of T-200.

## Out of scope
Sources, statuses and kinds (already handled in `CaptureValidation.ets`), the storage format, a UI message for a set-aside file.

## Pointers
"Needs from others" in report T-001; the `CaptureStore` promise in `CONTRACTS.md`.
