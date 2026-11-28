# T-100 Extraction fixtures and answer validation

- Track: understanding
- Owner: @Arsen1y24
- Status: ready
- Depends on: T-102 for the fixture files, T-300 for running the tests

## Goal
A fixed set of saved texts with the expected suggestion for each, and tests that prove a
wrong or malformed model answer never becomes an actionable suggestion.

## Paths
`entry/src/main/ets/services/ClaudeExtractor.ets`, `entry/src/main/ets/services/understanding/`, `entry/src/test/understanding/`.

## Acceptance
- [ ] The fixtures from T-102 are loaded by the tests; gaps found while testing are reported back, not patched silently.
- [ ] Tests cover: non-JSON answer, missing fields, impossible date, past date marked actionable, refusal, truncated answer.
- [ ] Answer parsing can be tested without a network call.
- [ ] `devecocli build` passes.
- [ ] Checked on: build and tests only; say whether any fixture was run against the real model.

## Out of scope
Changing the `Suggestion` type, adding on-device models, changing the prompt beyond what a failing fixture requires.

## Pointers
`ClaudeExtractor` promise in `CONTRACTS.md`; `PLATFORM_FACTS.md` on what the on-device Kits can and cannot do.
