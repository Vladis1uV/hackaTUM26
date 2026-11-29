# T-205 Repair stored captures without undoing the user's choice

- Track: actions
- Owner: @TalaMoana
- Status: dropped. The accept and dismiss statuses it repairs are replaced by tasks and plans (CP-03, "Redesign"). The Pura 70 check moves to T-207.
- Depends on: none

## Goal
A capture the user already accepted or dismissed is never offered again, a capture left
half-digested is picked up by the next night run, and the test for a file that cannot be
set aside really tests the guard. These are review findings from #1 and #20 that are open
on `main`.

## Paths
`entry/src/main/ets/data/CaptureValidation.ets`, `entry/src/main/ets/data/CaptureStore.ets`
(only if the guard needs it), and their tests under `entry/src/test/`.

## Acceptance
- [ ] A stored capture with status `added` or `dismissed` whose suggestion cannot be read keeps its status. It is not set back to `new`, so an event that is already in the calendar is not offered a second time.
- [ ] A stored capture with status `digested` and no suggestion is set back to `new`, so the next night run looks at it again.
- [ ] Every other case behaves as it does today. Unit tests cover the two cases above and fail on the current code.
- [ ] The test for an inbox file that cannot be set aside attempts the save, and fails when the guard in `CaptureStore.save()` is removed. Say in the report that you removed it and saw the failure.
- [ ] `node scripts/unit-test.mjs` and `devecocli build` pass.
- [ ] Checked on: build, unit tests and the emulator. The Pura 70 check below is run by @Vladis1uV on the pull request.

## Device check on the pull request (@Vladis1uV)
The one check T-200 left as "not run": on the Pura 70, a corrupt `captures.json` is set
aside and the next save does not overwrite it. Use the temporary page from report T-204;
do not commit it. Record the result in the report of this task.

## Out of scope
Changing the stored format, the contracts or the screens.

## Pointers
Report T-305, "Needs from others", findings 1, 2 and 4. Report T-204 for the set-aside
logic and its temporary page. `orchestration/CONTRACTS.md` for the statuses.
