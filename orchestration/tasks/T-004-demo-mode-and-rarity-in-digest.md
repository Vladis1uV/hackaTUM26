# T-004 Demo mode and rarity in the digest

- Track: ui
- Owner: @Vladis1uV
- Status: blocked by T-002, T-202, T-203
- Depends on: T-002, T-202, T-203

## Goal
The digest screen shows the whole demo: the mock user's history can be loaded and removed,
simulated calls appear, unusual items come first with the reason, and everything simulated
is labelled.

## Paths
`entry/src/main/ets/pages/`, `entry/src/main/ets/components/`, `entry/src/main/resources/` (not `profile/`).

## Acceptance
- [ ] A control loads the demo history and another removes it; real captures are untouched by removal.
- [ ] Demo data, the simulated night run and the simulated call source each carry a visible label.
- [ ] Suggestions are ordered by rarity score, and each shows its one-line reason.
- [ ] A simulated missed call appears in the digest as a suggestion to call back.
- [ ] The steps of `docs/demo-script.md` can be performed in order on the phone.
- [ ] `devecocli build` passes.
- [ ] Checked on: device.

## Out of scope
Changing the rarity rule or the call source, visual polish beyond readable.

## Pointers
`docs/demo-script.md`; reports T-202 and T-203 once they exist; "Needs from others" in report T-303.
