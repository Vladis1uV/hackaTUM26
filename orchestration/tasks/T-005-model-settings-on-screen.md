# T-005 Model settings on the digest page

- Track: ui
- Owner: @Vladis1uV
- Status: blocked by T-307
- Depends on: T-307

## Goal
The user can enter the model endpoint and its token on the phone and see which model the
digest will use.

## Paths
`entry/src/main/ets/pages/`, `entry/src/main/ets/components/`, `entry/src/main/resources/` (not `profile/`).

## Acceptance
- [ ] Fields for the endpoint address and the token; the token is never shown in full after saving.
- [ ] The page says which model answers and that only recognised text is sent to it.
- [ ] With nothing configured the night run does not start and says what is missing.
- [ ] `devecocli build` passes.
- [ ] Checked on: device.

## Out of scope
The extractor itself, choosing the model.

## Pointers
`Settings` in `CONTRACTS.md` after T-307; the key handling already on `DigestPage.ets`.
