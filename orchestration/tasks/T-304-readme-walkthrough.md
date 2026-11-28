# T-304 Follow the README from a clean clone

- Track: conductor
- Owner: @Arsen1y24
- Status: to do
- Depends on: none

## Goal
The build, sign, install and launch steps in the README are proven by someone who did not
write them, and the unverified items are filled in.

## Paths
`/README.md`.

## Acceptance
- [ ] On a clean clone the README steps are followed exactly; every step that fails or is unclear is fixed in the README.
- [ ] The four italic items are filled in: DevEco Studio version, emulator image name and version, the `.hap` file name, the menu path for automatic signing.
- [ ] `node scripts/unit-test.mjs` is documented as the test command.
- [ ] Checked on: build and emulator, or build only (say which).

## Out of scope
Rewriting sections that are correct, the platform-feedback content.

## Pointers
Report T-301, "Not done".
