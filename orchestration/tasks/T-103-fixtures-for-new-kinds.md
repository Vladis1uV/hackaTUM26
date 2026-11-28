# T-103 Bring the fixtures in line with the new contract

- Track: understanding
- Owner: @Ush1su
- Status: to do
- Depends on: none. T-101 uses the result.

## Goal
The fixture files use the kinds and sources the contract has now, and every kind has at
least two fixtures.

## Paths
`entry/src/test/understanding/fixtures/` (JSON files and the folder README).

## Acceptance
- [ ] No fixture expects `deadline`, `place` or `idea`; each is re-labelled with a kind from `SUGGESTION_KINDS`, with one line in the README saying what happened to deadlines and places.
- [ ] Screenshot fixtures have `source: "screenshot"`; the README no longer says screenshots are `photo`.
- [ ] `event`, `product`, `social_post`, `note` and `other` each have at least two fixtures.
- [ ] Every file is valid JSON in the documented shape.
- [ ] Checked on: review only; no build needed.

## Out of scope
Test code, fixtures for calls and messages (those come from the simulated source, T-203).

## Pointers
`SUGGESTION_KINDS` and `CAPTURE_SOURCES` in `entry/src/main/ets/model/Capture.ets`; notes in reports T-102 and T-302.
