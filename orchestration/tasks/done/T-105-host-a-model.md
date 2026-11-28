# T-105 Host a small open model and measure it on the fixtures

- Track: understanding
- Owner: @Ush1su
- Status: dropped (2026-11-28: the team chose an OpenAI model with an API key instead of hosting a model; see `docs/DECISIONS.md`)
- Depends on: none. Needs no DevEco toolchain.

## Goal
A small open model runs on a host the team controls and answers through an HTTP API, and
the team knows from the fixtures whether its answers are good enough for the demo.

## Paths
`docs/model-hosting.md`, `scripts/` (an evaluation script that runs on a computer).

## Acceptance
- [ ] The model is reachable over HTTPS with a token, through an OpenAI-compatible chat endpoint, and can be asked for JSON that follows a schema.
- [ ] `docs/model-hosting.md` says which model and why, how it is started, what it costs per hour, how long a cold start takes, and how to stop it. No address, token or account detail is in the repository.
- [ ] Every fixture was sent from a computer with the prompt the app uses; the report gives matches per fixture, typical latency, and the kinds of mistakes.
- [ ] A clear statement: good enough for the demo, or not, with the evidence.
- [ ] Checked on: a real run from a computer; no build needed.

## Out of scope
The client inside the app (T-106), fine-tuning, serving images.

## Pointers
The prompt and schema in `ClaudeExtractor.ets` and `AnswerParser.ets`; fixtures in `entry/src/test/understanding/fixtures/`; decision in `docs/DECISIONS.md`: only recognised text leaves the phone.
