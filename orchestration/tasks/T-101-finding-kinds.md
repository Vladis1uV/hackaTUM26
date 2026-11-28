# T-101 Recognise the kinds of findings in photos and screenshots

- Track: understanding
- Owner: @Arsen1y24
- Status: blocked by T-103
- Depends on: T-302 (done), T-103 for fixtures with the new kinds

## Goal
Extraction tells apart a poster or event, a label or advertised product, and a social
media post, and fills the fields each kind needs.

## Paths
`entry/src/main/ets/services/ClaudeExtractor.ets`, `entry/src/main/ets/services/understanding/`, `entry/src/test/understanding/`.

## Acceptance
- [ ] Each kind in the contract has at least two fixtures with the expected result.
- [ ] The schema and the prompt use the kinds in `SUGGESTION_KINDS`; the old kinds `deadline`, `place` and `idea` are gone.
- [ ] `sanitise` maps any kind that is not in `SUGGESTION_KINDS` to `other`.
- [ ] Text with no clear kind comes back as "other" and not actionable, rather than guessed.
- [ ] An answer that does not match the schema is rejected, not passed on.
- [ ] `devecocli build` passes.
- [ ] Checked on: build and tests; say which fixtures were run against the real model.

## Out of scope
Rarity, calendar actions, web lookups for prices or tickets.

## Pointers
T-100 for the fixture format; `PLATFORM_FACTS.md` for the recognition languages.
