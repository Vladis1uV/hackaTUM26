# T-100 Extraction fixtures and answer validation

- Track: understanding
- Owner: @Arsen1y24
- Status: ready
- Depends on: T-300 for running the tests; the fixtures can be written before

## Goal
A fixed set of saved texts with the expected suggestion for each, and tests that prove a
wrong or malformed model answer never becomes an actionable suggestion.

## Paths
`entry/src/main/ets/services/ClaudeExtractor.ets`, `entry/src/main/ets/services/understanding/`, `entry/src/test/understanding/`.

## Acceptance
- [ ] At least eight fixtures: English and German posters, a note with a relative date, text without a date, text containing an instruction aimed at the model, empty text.
- [ ] Tests cover: non-JSON answer, missing fields, impossible date, past date marked actionable, refusal, truncated answer.
- [ ] Answer parsing can be tested without a network call.
- [ ] `devecocli build` passes.
- [ ] Checked on: build and tests only; say whether any fixture was run against the real model.

## Out of scope
Changing the `Suggestion` type, adding on-device models, changing the prompt beyond what a failing fixture requires.

## Pointers
`ClaudeExtractor` promise in `CONTRACTS.md`; `PLATFORM_FACTS.md` on what the on-device Kits can and cannot do.
