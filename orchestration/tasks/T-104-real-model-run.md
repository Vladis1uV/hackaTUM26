# T-104 Run the fixtures against the OpenAI model

- Track: understanding
- Owner: @Arsen1y24
- Status: to do
- Depends on: none (T-106 is merged). Needs the key in the environment (`OPENAI_API_KEY`); it is never written to a file.

## Goal
Know before the demo that the request the app sends is accepted, and how often the
answers match the fixtures.

## Paths
`scripts/` (a new script), `entry/src/test/understanding/`.

## Acceptance
- [ ] A script sends each fixture with the same request body the app builds and compares the answer with the expectation using the rules in the fixtures README.
- [ ] The key is read from the environment; nothing in the repository or the output contains it.
- [ ] The report states: request accepted or not (with the error if not), matches per fixture, typical latency, and the fixtures that fail with the reason.
- [ ] A request-shape error is reported to the orchestrator at once; it is fixed inside this task only if the fix is in the extractor.
- [ ] Checked on: a real run; say how many requests were sent and roughly what they cost.

## Out of scope
Tuning the prompt until every fixture passes, running in CI.

## Pointers
The fixtures README for the comparison rules; the extractor from T-106.
