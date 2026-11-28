# T-202 Mock user history and rarity scoring

- Track: actions
- Owner: @TalaMoana
- Status: done (merged; the device check on the Pura 70 is still open, see T-200)
- Depends on: T-302 (done)

## Goal
The app can load an artificial history for a mock user, and a simple rule scores how
unusual a new finding is against that history.

## Paths
`entry/src/main/ets/services/actions/`, `entry/src/main/ets/data/`, `entry/src/test/actions/`.

## Acceptance
- [ ] Demo history can be loaded and removed; every item in it is marked as demo data.
- [ ] A scoring function takes a finding and the history and returns a score with a one-line reason.
- [ ] The rule is simple enough to explain in one sentence, and is covered by tests for a common and a rare case.
- [ ] Real captures are never mixed up with demo data when the history is removed.
- [ ] `devecocli build` passes.
- [ ] Checked on: build and tests by the owner.
- [ ] Device check on the pull request by @Vladis1uV: demo history loads and is removed.

## Out of scope
Learning models, the UI for loading the history (a `ui` task), changing the contract.

## Pointers
`SPEC.md`: "stands out" is simple rarity against the history.
