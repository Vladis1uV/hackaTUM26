# T-104 Run the fixtures against the real model

- Track: understanding
- Owner: @Arsen1y24
- Status: blocked by T-101
- Depends on: T-101. Needs an API key in the environment; it is never written to a file.

## Goal
Know before the demo that the request the app sends is accepted by the model, and how
often the answers match the fixtures.

## Paths
`scripts/` (a new script), `entry/src/test/understanding/`.

## Acceptance
- [ ] A script sends each fixture with the same request body the app builds and compares the answer with the expectation using the rules in the fixtures README.
- [ ] The key is read from `ANTHROPIC_API_KEY`; nothing in the repository or the output contains it.
- [ ] The report states: request accepted or not (with the error if not), matches per fixture, and the fixtures that fail with the reason.
- [ ] A request-shape error is reported to the orchestrator at once; it is fixed inside this task only if the fix is in `ClaudeExtractor.ets`.
- [ ] Checked on: a real run; say how many requests were sent.

## Out of scope
Tuning the prompt until every fixture passes, running in CI.

## Pointers
`ClaudeExtractor.buildBody`; the request has never been sent to the real service (risk in CP-02).
