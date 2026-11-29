# T-107 Remove the code the night ranker replaced

- Track: understanding
- Owner: @Vladis1uV
- Status: dropped (CP-05: T-600 removes this code)
- Depends on: T-006 (the screens must no longer use the old path). Rewritten at CP-03: the malformed-key message moved to T-108.

## Goal
The code contains one model path, the one the documents disclose.

## Paths
`entry/src/main/ets/services/understanding/`, `entry/src/main/ets/services/ClaudeExtractor.ets`,
and their tests and fixtures under `entry/src/test/understanding/`. Files of other tracks
that become unused are listed in the report, not removed.

## Acceptance
- [ ] `ClaudeExtractor.ets` is removed with its tests and every mention in the fixtures README.
- [ ] `OpenAiExtractor`, `ExtractionPrompt` and the per-item fixtures are removed if nothing on `main` calls them; what the ranker shares with them stays.
- [ ] The report lists what is now unused in other tracks (`DigestService`, `Rarity`, the digest page, the `Suggestion` type) for the orchestrator.
- [ ] `node scripts/unit-test.mjs` and `devecocli build` pass.
- [ ] Checked on: build and unit tests.

## Out of scope
Anything the submission needs. If the freeze comes first, this task is dropped.
