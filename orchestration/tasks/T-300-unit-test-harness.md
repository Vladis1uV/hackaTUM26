# T-300 Unit test harness

- Track: conductor
- Owner: @Vladis1uV
- Status: ready
- Depends on: none

## Goal
Local unit tests can be written under `entry/src/test/<track>/` and run from the command
line, with one real test proving it.

## Paths
`entry/src/test/`, `/oh-package.json5`, `/entry/oh-package.json5`, build configuration.

## Acceptance
- [ ] One command runs the unit tests; it is documented in `AGENTS.md`.
- [ ] A test for `localDateTimeToMillis` covers a valid date, an impossible date and a time skipped by daylight saving.
- [ ] `devecocli build` still passes.
- [ ] Checked on: build and tests only.

## Out of scope
UI tests, device tests, coverage targets.

## Pointers
The reviewer of PR #1 reproduced the date cases outside HarmonyOS; those are the first tests to port.
