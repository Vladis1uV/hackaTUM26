# T-108 Night ranker: one model call for the whole day

- Track: understanding
- Owner: @Arsen1y24
- Status: to do
- Depends on: none. The contract is `entry/src/main/ets/model/Item.ets`.

## Goal
`OpenAiNightRanker implements NightRanker`: one request carries the day's captures, the
user profile and the open items; the answer is new tasks and plans with an importance and
a group, and new importances for the open items.

## Paths
`entry/src/main/ets/services/understanding/` (new files), tests under
`entry/src/test/understanding/`.

## Acceptance
- [ ] One `POST /v1/responses` per night run, same model, headers, `store: false` and strict structured output as `OpenAiExtractor`. The error mapping and the single retry are reused, not copied.
- [ ] The request carries exactly `NightInput`: `now`, the profile, the captures (id, source, savedAt, text) and the known items (id, type, title, rank). A test pins the top-level keys of the body. No image, no key, nothing else.
- [ ] Limits: each text is clipped to 1500 characters; at most 40 captures and 60 known items are sent, the newest captures and the highest ranked items first.
- [ ] The prompt tells the model: a capture is a task (something to do soon), a plan (something to do some time) or nothing; a plan gets one group from `PLAN_GROUPS`; importance is from 0 to 1 and takes the profile into account (likes, routine, habits); known items may get a new importance when the new captures change how much they matter; relative dates are read from `savedAt`.
- [ ] The parser never lets a bad answer through: an item for an unknown capture id or an update for an unknown item id is dropped; an unknown group becomes `other`; a task gets group `other`; importance is clamped to 0..1; a date that is not `YYYY-MM-DDTHH:MM` becomes empty; at most one item per capture; an answer that is not the schema at all throws `ExtractionError`.
- [ ] An HTTP 400 that carries the `x-openai-authorization-error` header is reported as "The demo setup is incomplete: the OpenAI API key is malformed. Check it on the Demo setup screen." and is not retried.
- [ ] Unit tests cover the request, each parser rule above and the failures. `node scripts/unit-test.mjs` and `devecocli build` pass; compile the new files through a temporary import and say so in the report.
- [ ] Checked on: build and unit tests. The real run is T-104.

## Out of scope
Storing or ordering items (T-206), the screens (T-006), removing the old extractor (T-107).

## Pointers
`model/Item.ets`; `OpenAiProtocol.ets`, `OneRetry.ets`, `ExtractionPrompt.ets`; report T-106;
`orchestration/SPEC.md`, "How the night run ranks".
