# T-107 Extractor loose ends: strict answers, a clear message for a malformed key, one provider

- Track: understanding
- Owner: @Arsen1y24
- Status: to do
- Depends on: none. Do T-104 first: it is on the path to the submission, this is not.

## Goal
The answer parser accepts only what the schema allows, a malformed key is named as such,
and the code contains one model provider, the one the documents disclose.

## Paths
`entry/src/main/ets/services/understanding/`, `entry/src/main/ets/services/ClaudeExtractor.ets`
(removal), and their tests and fixtures under `entry/src/test/understanding/`.

## Acceptance
- [ ] `readSuggestion` rejects an answer that has a field the schema does not allow. A unit test covers it. (Review finding from #18.)
- [ ] An HTTP 400 that carries the `x-openai-authorization-error` header is reported as "The demo setup is incomplete: the OpenAI API key is malformed. Check it on the Demo setup screen." and is not retried. Today it reads "Bad Request". A unit test covers it.
- [ ] `ClaudeExtractor.ets` is removed, with its tests and every mention in the fixtures README. Nothing on `main` calls it since T-005. If something still needs it, stop and say so in the report instead of removing it.
- [ ] `node scripts/unit-test.mjs` and `devecocli build` pass. The extractor is reachable from `DigestPage` now, so the build does compile it.
- [ ] Checked on: build and unit tests.

## Out of scope
Prompt changes, a different model, the screens.

## Pointers
Report T-005, "Notes for the orchestrator" (the 400 seen on the Pura 70). Report T-305,
finding 3. `OpenAiProtocol.ets` for the error mapping.
