# T-104 Run the fixtures against the self-hosted model

- Track: understanding
- Owner: @Arsen1y24
- Status: blocked by T-105, T-106
- Depends on: T-105, T-106. Needs the endpoint address and token in the environment; they are never written to a file.

## Goal
Know before the demo how often the self-hosted model's answers match the fixtures when
they go through the same parsing the app uses.

## Paths
`scripts/` (a new script), `entry/src/test/understanding/`.

## Acceptance
- [ ] A script sends each fixture with the same request body the app builds and compares the answer with the expectation using the rules in the fixtures README.
- [ ] The endpoint and token are read from the environment; nothing in the repository or the output contains them.
- [ ] The report states the matches per fixture and the fixtures that fail, with the reason.
- [ ] Checked on: a real run; say how many requests were sent.

## Out of scope
Tuning the prompt until every fixture passes, running in CI.

## Pointers
The fixtures README for the comparison rules; report T-105 for the model's behaviour.
