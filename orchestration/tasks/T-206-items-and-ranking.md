# T-206 Item store and ranking rules

- Track: actions
- Owner: @TalaMoana
- Status: to do
- Depends on: none. The contract is `entry/src/main/ets/model/Item.ets`.

## Goal
Tasks and plans are stored on the phone and ordered by rank, and the rules that the user's
answers and the night run apply to them exist as pure, tested functions.

## Paths
`entry/src/main/ets/data/` (new `ItemStore.ets`, `ItemValidation.ets`),
`entry/src/main/ets/services/actions/Ranking.ets`, tests under `entry/src/test/actions/`.

## Acceptance
- [ ] `ItemStore`: `load()` never throws; `save()` is atomic like `CaptureStore.save()`; the file is `items.json`; an unreadable file is set aside, never overwritten (reuse `InboxRecovery`).
- [ ] `morningLists(items)` returns two lists of open, not snoozed tasks, ordered by `itemRank`, highest first:
  - `fromLastNight`: tasks whose `runDay` is the newest `runDay` in the store and whose rank is at least `IMPORTANCE_THRESHOLD`;
  - `earlier`: tasks from older run days;
  - together never more than `MORNING_LIMIT`. When both have more than fit, `earlier` keeps up to 3 places and `fromLastNight` gets the rest.
- [ ] `plansByGroup(items)` returns the open plans per group in `PLAN_GROUPS` order, ranked inside a group; empty groups are left out.
- [ ] `markDone(items, id)` sets the status to `done`. `remindLater(items, id)` adds `REMIND_LATER_STEP` to `adjust` and sets `snoozed`. Both work for tasks and plans and return whether anything changed.
- [ ] `applyNight(items, result, captureIds, runDay)` does, in this order:
  1. every open task with `shown` and not `snoozed` loses `IGNORED_STEP` from `adjust` (it was shown and ignored);
  2. `shown` and `snoozed` are cleared on every item;
  3. each `RankUpdate` replaces the `importance` of its item; `adjust` is kept;
  4. each `RankedItem` becomes a new open item with `adjust` 0 and the given `runDay`;
  5. when more than `PLAN_LIMIT` plans are open, the lowest ranked are removed;
  6. the tasks `morningLists` now returns get `shown`.
- [ ] `adjust` stays between -1 and 1. Items with status `done` are never shown and never sent to the model; `knownItems(items)` returns the open ones as `KnownItem[]`.
- [ ] Unit tests cover every rule above, including the limits at 8 and 30. `node scripts/unit-test.mjs` and `devecocli build` pass.
- [ ] Checked on: build and unit tests.

## Out of scope
Calling the model (T-108), collecting captures and demo data (T-207), the screens (T-006).

## Pointers
`model/Item.ets`; `CaptureStore.ets`, `InboxRecovery.ets`, `CaptureValidation.ets` for the
storage pattern; `orchestration/SPEC.md`, "How the night run ranks".
