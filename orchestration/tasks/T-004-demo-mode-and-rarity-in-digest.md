# T-004 Demo mode and rarity in the digest

- Track: ui
- Owner: @Vladis1uV
- Status: to do
- Depends on: none (T-002, T-202 and T-203 are merged)

## Goal
The screens show the whole demo: the mock user's history can be loaded and removed,
simulated calls and messages appear, unusual items come first with the reason, and
everything simulated is labelled.

## Paths
`entry/src/main/ets/pages/`, `entry/src/main/ets/components/`, `entry/src/main/resources/` (not `profile/`).

## Acceptance
- [ ] A control loads the demo history and another removes it; real captures are untouched by removal.
- [ ] `withSimulatedCaptures` is called so simulated calls and messages enter the digest.
- [ ] `applyRarity` is called after `DigestService.run` returns; the digest list uses `unusualFirst` and shows `rarityReason`.
- [ ] Captures with `demo: true`, the simulated night run and the simulated call source each carry a visible label.
- [ ] The Today list leaves out demo history.
- [ ] The steps of `docs/demo-script.md` can be performed in order on the phone.
- [ ] `devecocli build` passes.
- [ ] Checked on: device.

## Out of scope
Changing the rarity rule or the simulated source, visual polish beyond readable.

## Pointers
"Needs from others" in reports T-202, T-203 and T-303; `docs/demo-script.md`.
