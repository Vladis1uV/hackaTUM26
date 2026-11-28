# T-307 Extractor interface and the OpenAI key in the contracts

- Track: conductor
- Owner: @Arsen1y24
- Status: to do
- Depends on: none. T-106 and T-005 wait for this.

## Goal
The contracts describe one extractor interface that does not name a provider, and where
the OpenAI API key lives, so the digest can switch to the OpenAI model without touching
the screens again.

## Paths
`entry/src/main/ets/model/`, `entry/src/main/ets/data/Settings.ets`, `entry/src/main/ets/services/DigestService.ets`, `orchestration/CONTRACTS.md`.

## Acceptance
- [ ] One extractor interface: text, the day it was saved and the current time in; a validated `Suggestion` out, or an error whose message can be shown. `DigestService` depends on the interface, not on a class.
- [ ] `Settings` stores the OpenAI API key on the device only, and it stays out of backup as the existing key does. Whether the old key entry is reused or replaced is stated in the report.
- [ ] `CONTRACTS.md` lists the interface, the key setting and the services from T-202 and T-203 (`DemoHistory`, `Rarity`, the simulated source).
- [ ] Existing code still builds and the unit tests pass.
- [ ] Checked on: build and tests.

## Out of scope
The OpenAI extractor (T-106), the screen (T-005), removing the Anthropic extractor.

## Pointers
The model decision in `docs/DECISIONS.md`; "Model for the digest" in report T-002; the backup allowlist in `resources/base/profile/backup_config.json`.
