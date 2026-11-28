# T-302 Extend the contracts for the four features

- Track: conductor
- Owner: @Vladis1uV
- Status: ready
- Depends on: none. Tasks T-101, T-202 and T-203 depend on this one.

## Goal
The shared model can express every input and every kind of finding in the spec, so the
other tracks can build on it without changing it again.

## Paths
`entry/src/main/ets/model/`, `orchestration/CONTRACTS.md`.

## Acceptance
- [ ] `CaptureSource` covers photo, screenshot, note and the simulated call source.
- [ ] A capture can be marked as demo data, and a suggestion can carry a rarity score and the reason it stands out.
- [ ] Suggestion kinds cover an event, a product or label, a social post, a note to act on, and a call to return.
- [ ] Existing code still builds; `CONTRACTS.md` matches the source.
- [ ] `devecocli build` passes.
- [ ] Checked on: build only.

## Out of scope
Any logic that fills the new fields.

## Pointers
`SPEC.md` features table; the status rules in `CONTRACTS.md`.
