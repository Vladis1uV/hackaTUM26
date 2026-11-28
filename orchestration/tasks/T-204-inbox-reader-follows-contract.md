# T-204 Inbox reader follows the contract and never loses an unreadable inbox

- Track: actions
- Owner: @TalaMoana
- Status: to do
- Depends on: none. T-003, T-203 and T-200 wait for this.

## Goal
The inbox accepts every source and status in the contract, stored kinds match the contract,
and a file that cannot be read is set aside instead of being overwritten by the next save.

## Paths
`entry/src/main/ets/data/`, `entry/src/test/actions/`.

## Acceptance
- [ ] `CaptureStore` uses `CAPTURE_SOURCES` and `CAPTURE_STATUSES` from the model; a screenshot, call or message capture survives a load.
- [ ] A stored suggestion whose kind is not in `SUGGESTION_KINDS` is read as `other`.
- [ ] When the file exists but cannot be read or parsed, `load()` still returns an empty inbox and does not throw, and the file is renamed aside (`captures.json.corrupt-<time>`) so the next `save()` cannot replace it.
- [ ] A missing file and an empty file are not treated as corrupt.
- [ ] The logic that decides this is covered by unit tests without Kit calls.
- [ ] `devecocli build` and `node scripts/unit-test.mjs` pass.
- [ ] Checked on: build, tests and the emulator; the Pura 70 check is part of T-200.

## Out of scope
Changing the storage format, the UI message for a set-aside file.

## Pointers
"Needs from others" in reports T-001 and T-302; the `CaptureStore` promise in `CONTRACTS.md`, which already describes the behaviour this task implements.
