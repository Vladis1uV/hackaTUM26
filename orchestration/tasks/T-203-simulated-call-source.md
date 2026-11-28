# T-203 Simulated call and message source

- Track: actions
- Owner: @TalaMoana
- Status: blocked by T-204
- Depends on: T-302 (done), T-204 (the inbox must accept call and message sources first)

## Goal
A source that produces missed-call and unanswered-message captures from built-in sample
data, so the digest can suggest calling back or replying.

## Paths
`entry/src/main/ets/services/actions/`, `entry/src/test/actions/`.

## Acceptance
- [ ] The source returns captures marked as simulated, in the shape the digest already handles.
- [ ] Nothing reads the real call log or messages, and no permission for them is requested.
- [ ] A missed call from someone the mock user usually calls back scores as worth a reminder.
- [ ] `devecocli build` passes.
- [ ] Checked on: build and tests.

## Out of scope
Real telephony APIs, placing calls, the UI label for simulated items (a `ui` task).

## Pointers
`PLATFORM_FACTS.md`; T-202 for rarity.
