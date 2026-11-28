# T-307 Contract for a model endpoint the user configures

- Track: conductor
- Owner: @Arsen1y24
- Status: to do
- Depends on: none. T-106 and T-005 wait for this.

## Goal
The contracts say how the app talks to a model that is not fixed in the code: where the
address and token live, and what an extractor promises regardless of the host.

## Paths
`entry/src/main/ets/model/`, `entry/src/main/ets/data/Settings.ets`, `orchestration/CONTRACTS.md`.

## Acceptance
- [ ] One extractor interface: text, the day it was saved and the current time in; a validated `Suggestion` out, or an error whose message can be shown. `DigestService` depends on the interface, not on a class.
- [ ] `Settings` stores the endpoint address and the token on the device only, next to the existing key, and both stay out of backup as today.
- [ ] `CONTRACTS.md` lists the interface, the settings and the new services from T-202 and T-203 (`DemoHistory`, `Rarity`, the simulated source).
- [ ] Existing code still builds and the unit tests pass.
- [ ] Checked on: build and tests.

## Out of scope
The client for the self-hosted endpoint (T-106), the screen fields (T-005), removing the existing extractor.

## Pointers
"Model for the digest" in report T-002; the backup allowlist in `resources/base/profile/backup_config.json`.
