# T-106 Extractor for the self-hosted model

- Track: understanding
- Owner: @Arsen1y24
- Status: blocked by T-307
- Depends on: T-307; T-105 for the endpoint's exact behaviour

## Goal
The app can get a suggestion from the team's own model endpoint, with the same validation
and the same error behaviour as the existing extractor.

## Paths
`entry/src/main/ets/services/understanding/`, `entry/src/main/ets/services/ClaudeExtractor.ets`, `entry/src/test/understanding/`.

## Acceptance
- [ ] A second extractor implements the interface from T-307 and calls an OpenAI-compatible chat endpoint with the address and token from `Settings`.
- [ ] Answers go through the existing `AnswerParser`; a malformed, refused or cut-off answer never becomes an actionable suggestion.
- [ ] Missing address, missing token, an unreachable host, a slow cold start and an error status each give a message fit to show; transient failures are retried once.
- [ ] The 401 message of the existing extractor no longer points to a Settings screen that does not exist.
- [ ] Request building and answer handling are covered by unit tests without a network call.
- [ ] `devecocli build` and `node scripts/unit-test.mjs` pass.
- [ ] Checked on: build and tests; the run against the real endpoint is T-104.

## Out of scope
Hosting (T-105), the screen fields (T-005), sending images.

## Pointers
Report T-002, "Needs from others" and "Model for the digest"; whether an ordinary app may call plain HTTP is unverified, so require HTTPS.
