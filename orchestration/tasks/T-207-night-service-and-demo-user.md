# T-207 Night service and the mock user

- Track: actions
- Owner: @Vladis1uV
- Status: blocked by T-206
- Depends on: T-206. T-108 is not needed: the service takes any `NightRanker`, and the tests use a fake one.

## Goal
One call runs the night: it gathers what was saved, asks the ranker once, applies the
answer and saves. The mock user has a profile and items from earlier days, so the morning
screen is full before the first run and without a model key.

## Paths
`entry/src/main/ets/services/actions/NightService.ets`,
`entry/src/main/ets/data/DemoProfile.ets`, `entry/src/main/ets/data/DemoItems.ets`, tests
under `entry/src/test/actions/`.

## Acceptance
- [ ] `NightService` is built with a `NightRanker`. `run(captures, items, apiKey, now)` sends every capture with status `new` or `failed`, plus today's simulated calls and messages (`withSimulatedCaptures`), the profile and `knownItems(items)` in one `rank` call.
- [ ] On success: `applyNight` is applied, captures that were sent become `digested`, both stores are saved, and the result says how many tasks and plans were added.
- [ ] On failure: nothing in the items changes, the sent captures become `failed` with the error's message, and the message is returned as it is. `run` never throws.
- [ ] With no new capture the model is not called; the ignored-task rule and the new morning lists are still applied.
- [ ] `DEMO_PROFILE: UserProfile` describes the mock user: what they like, their daily routine, their weekend habits (for example plays games at the weekend). Plain sentences, no real person.
- [ ] `withDemoItems(items, now)` adds about 6 tasks and 14 plans from earlier days, in at least 5 groups, with ranks spread from 0.2 to 0.9, all `demo: true`, without doubling them. `withoutDemoItems(items)` removes exactly those.
- [ ] `DigestNotifier` is called after a run as it is today.
- [ ] Unit tests with a fake ranker cover success, failure and the empty day. `node scripts/unit-test.mjs` and `devecocli build` pass.
- [ ] Checked on: build, unit tests and the emulator.

## Device check on the pull request (@Vladis1uV)
On the Pura 70: a corrupt `items.json` or `captures.json` is set aside and the next save
does not overwrite it. This is the check T-200 left as "not run". Record the result in the
report.

## Out of scope
The screens (T-006), the ranker (T-108), the old `DigestService`, which stays until T-107.

## Pointers
`model/Item.ets`; `DemoHistory.ets` and `SimulatedContacts.ets` for the pattern; report T-204
for the temporary page of the device check.
