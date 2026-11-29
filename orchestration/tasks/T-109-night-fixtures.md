# T-109 Fixtures for the night ranker

- Track: understanding
- Owner: @Vladis1uV
- Status: to do
- Depends on: none

## Goal
A set of days to send to the model in T-104, each with what a sensible answer looks like,
so the team knows whether the ranking is good before the demo.

## Paths
`entry/src/test/understanding/fixtures/night/` (JSON files and a README).

## Acceptance
- [ ] Five fixture days as JSON, each a complete `NightInput` (see `model/Item.ets`): `now`, a profile, 6 to 12 captures, 0 to 10 known items. Texts in English and German, written the way text recognition returns them (line breaks, capitals, noise).
- [ ] The days cover: posters and screenshots of events, a missed call from a close person, a homework or work note, advertisements, a recipe, a game release, text with nothing to do, and one day with no known items.
- [ ] Each fixture has an `expect` part: per capture `task`, `plan` or `none`; for a plan the accepted groups; for importance a band (`low` under 0.4, `mid`, `high` from 0.6); and the captures that must rank above others for this profile (for example the game release for a profile that plays at the weekend).
- [ ] Two days are the same captures with two different profiles, and the expectation differs.
- [ ] The README states the comparison rules in plain words, so the script in T-104 can apply them.
- [ ] Every file is valid JSON; say in the report how that was checked. No real person, phone number or address.
- [ ] Checked on: review only.

## Out of scope
Code, running anything against the model.

## Pointers
`entry/src/test/understanding/fixtures/README.md` for the existing style; `model/Item.ets`
for the field names and `PLAN_GROUPS`.
