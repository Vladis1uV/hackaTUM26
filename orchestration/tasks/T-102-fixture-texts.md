# T-102 Fixture texts and expected results

- Track: understanding
- Owner: @Ush1su
- Status: ready
- Depends on: none. T-100 and T-101 use these files.

## Goal
A set of realistic saved texts, each with the result a person would expect, written as
data files that the extraction tests can load. No toolchain is needed to write them.

## Paths
`entry/src/test/understanding/fixtures/` (JSON files only).

## Acceptance
- [ ] At least twelve fixtures as JSON: the saved text, the day it was saved, the current day, and the expected kind, title, start, end, location and whether it is actionable.
- [ ] They cover: English and German event posters, a product label or advertisement, a social media post, a note with a relative date ("tomorrow", "next Friday"), a note with no date, text with recognition errors, text containing an instruction aimed at the model, empty text, a past event.
- [ ] Texts read like real recognition output: broken lines, stray characters, mixed case.
- [ ] Every file is valid JSON and follows one documented shape (a short README in the folder).
- [ ] No personal data, real phone numbers or real names of private people.
- [ ] Checked on: review only; no build needed.

## Out of scope
Test code, changes to the extractor or the prompt.

## Pointers
`Suggestion` in `CONTRACTS.md`; the date format `YYYY-MM-DDTHH:MM`; `PLATFORM_FACTS.md` for the recognition languages.
