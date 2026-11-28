# T-106 Extractor for the OpenAI model

- Track: understanding
- Owner: @Arsen1y24
- Status: blocked by T-307
- Depends on: T-307

## Goal
The digest gets its suggestions from an OpenAI model, with the same validation and the
same error behaviour the existing extractor has.

## Paths
`entry/src/main/ets/services/understanding/`, `entry/src/main/ets/services/ClaudeExtractor.ets`, `entry/src/test/understanding/`.

## Acceptance
- [ ] A new extractor implements the interface from T-307 and calls the OpenAI API over HTTPS with the key from `Settings`. The request shape comes from the current OpenAI documentation, not from memory, and the report links the page used.
- [ ] The model name is one constant, chosen for structured JSON answers at low cost; the report says which and why, and the orchestrator records it in `docs/DECISIONS.md`.
- [ ] The answer is requested as JSON that follows the suggestion schema and goes through the existing `AnswerParser`; a malformed, refused or cut-off answer never becomes an actionable suggestion.
- [ ] A missing key, a rejected key, a rate limit, a timeout and a server error each give a message fit to show; transient failures are retried once.
- [ ] No message points to a Settings screen that does not exist: the key is entered on the digest page.
- [ ] Only recognised text and the two dates are sent. No image, no capture id, no device data.
- [ ] Request building and answer handling are covered by unit tests without a network call.
- [ ] `devecocli build` and `node scripts/unit-test.mjs` pass.
- [ ] Checked on: build and tests; the run against the real service is T-104.

## Out of scope
The screen (T-005), sending images, deleting the Anthropic extractor (it stays unused until the team decides).

## Pointers
The prompt and schema in `ClaudeExtractor.ets`; `AnswerParser.ets`; report T-002, "Needs from others".
