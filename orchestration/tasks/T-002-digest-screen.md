# T-002 Morning digest: run the night step, accept or dismiss

- Track: ui
- Owner: @Vladis1uV
- Status: ready
- Depends on: T-001

## Goal
The user can enter the API key, start the night run from a button labelled as a
simulation, and then accept a suggestion into the calendar or dismiss it.

## Paths
`entry/src/main/ets/pages/`, `entry/src/main/ets/components/`, `entry/src/main/resources/` (not `profile/`).

## Acceptance
- [ ] The API key can be entered and is kept on the device; it is never shown in full after saving.
- [ ] The night-run button is labelled as a simulation and shows progress per item.
- [ ] Each digested capture shows title, date and place; a failed one shows its error and can be retried.
- [ ] Accept adds a calendar event and marks the capture `added`; dismiss marks it `dismissed`.
- [ ] `devecocli build` passes.
- [ ] Checked on: device.

## Out of scope
Changing how extraction or the calendar work, background scheduling, a home-screen card.

## Pointers
`DigestService`, `CalendarService`, `Settings` in `CONTRACTS.md`.
