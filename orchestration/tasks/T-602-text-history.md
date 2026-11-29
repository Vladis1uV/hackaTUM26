# T-602 30-day history of texts, with the demo month

- Track: actions
- Owner: @Vladis1uV
- Status: blocked by T-600
- Depends on: T-600.

## Goal
The app keeps the texts of the person's photos and screenshots for the last 30 days, the
memory the "system model" judges against. For the demo, a mock month is loaded from Demo setup.

## Paths
`entry/src/main/ets/model/History.ets`, `entry/src/main/ets/data/HistoryStore.ets`,
`entry/src/main/ets/data/DemoMonth.ets`, `entry/src/main/ets/pages/DemoSetupPage.ets`, tests
under `entry/src/test/actions/`.

## Acceptance
- [ ] `HistoryStore` returns the `HistoryText`s of the last `HISTORY_DAYS` days: the captures already read, plus the demo month when loaded. Older entries are dropped on save.
- [ ] The history sent to the model is capped (about 150 entries and 15,000 characters; newest kept), so the night request stays small. The cap is a constant and unit-tested.
- [ ] The demo month describes one believable person, written so that the demo images are unusual for them: for example someone whose screenshots are work chats, bus times and groceries, and who never saves concerts or sport. Each entry is `demo: true`. It agrees with the demo calls of T-601 (Mom, a colleague).
- [ ] Demo setup has "Load demo month" and "Remove demo month"; removing touches only `demo: true` entries.
- [ ] Storage follows `CaptureStore`'s rules: a file that cannot be read is set aside, never overwritten.
- [ ] `node scripts/unit-test.mjs` and `devecocli build` pass.
- [ ] Checked on: build and unit tests; the emulator check is part of T-603.

## Out of scope
A profile written by hand (likes, routine): the history is the profile. Calls (T-601).

## Pointers
`data/CaptureStore.ets`, `data/InboxRecovery.ets`; `orchestration/CONTRACTS.md`, CP-05 section.
