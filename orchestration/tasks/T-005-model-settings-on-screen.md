# T-005 OpenAI key on the digest page

- Track: ui
- Owner: @Vladis1uV
- Status: blocked by T-307
- Depends on: T-307

## Goal
The digest page asks for the OpenAI API key and tells the user plainly what is sent where.

## Paths
`entry/src/main/ets/pages/`, `entry/src/main/ets/components/`, `entry/src/main/resources/` (not `profile/`).

## Acceptance
- [ ] The key field and its texts name the OpenAI API key; the key is never shown in full after saving.
- [ ] The page says that only the recognised text is sent to OpenAI, and that photos stay on the phone.
- [ ] With no key the night run does not start and says what is missing.
- [ ] `devecocli build` passes.
- [ ] Checked on: device.

## Out of scope
The extractor itself, choosing the model.

## Pointers
`Settings` in `CONTRACTS.md` after T-307; the key handling already on `DigestPage.ets`.
