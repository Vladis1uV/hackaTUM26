# T-005 Hidden demo setup for the model key

- Track: ui
- Owner: @Vladis1uV
- Status: to do
- Depends on: T-307 (done). Do it after T-004 and T-003: all three change the same pages.

## Goal
In the normal flow the model looks like a part of the system: no key field anywhere. The
key is entered once on a separate setup screen that an ordinary user would not reach, and
the screens say honestly that the system model is simulated through a cloud model.

## Paths
`entry/src/main/ets/pages/`, `entry/src/main/ets/components/`, `entry/src/main/resources/` (not `profile/`).

## Acceptance
- [ ] The digest page has no key field and no key status. Where the model is mentioned, the text says it is the system model, simulated: recognised text is sent to an OpenAI model, photos stay on the phone.
- [ ] A separate "Demo setup" screen holds the OpenAI key field, read and saved with `getOpenAiApiKey()` / `setOpenAiApiKey()`; the key is never shown in full after saving.
- [ ] The setup screen is reached by a deliberate gesture that is written in the README (for example a long press on the page title), not by a visible button in the normal flow.
- [ ] With no key saved, the night run does not start and says the demo is not set up, naming the setup screen. It does not ask for a key on the spot.
- [ ] The key entered before this change is still used, or the report says it must be entered again.
- [ ] `devecocli build` passes.
- [ ] Checked on: device.

## Out of scope
The extractor (T-106), choosing the model, a proxy server, building the key into the package.

## Pointers
The decision in `docs/DECISIONS.md` and the reasons a built-in key was rejected; "Needs from others" in report T-307; the key handling now on `DigestPage.ets`.
