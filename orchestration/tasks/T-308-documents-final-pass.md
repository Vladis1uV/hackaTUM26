# T-308 Final pass over the README and the demo script

- Track: conductor
- Owner: @Vladis1uV
- Status: blocked by T-006
- Depends on: T-006 (the documents must describe the screens that are submitted). Do T-109 first.

## Goal
The README and the demo script describe `main` as it is after T-005: one provider, the
hidden "Demo setup" screen, and what a judge can and cannot see on the emulator.

## Paths
`/README.md`, `/AI_WORKFLOW.md`, `/docs/demo-script.md`.

## Acceptance
- [ ] The README, the demo script and the disclosure describe the flow of CP-03 "Redesign": one model call per night, tasks in two morning lists, plans in groups, Done and Remind later. The disclosure names what is sent: saved text, the mock user's profile, and the titles of open items.
- [ ] The README section "Demo setup: the model key" names the gesture: open Morning digest and hold its title for about two seconds; enter the OpenAI API key there once. It says the key is stored on the phone and sent only to OpenAI, to authenticate the requests.
- [ ] No sentence says the request goes to the Anthropic API, that a key field is on the digest page, or that something happens "once T-106 / T-005 lands". The digest calls the OpenAI model `gpt-6-luna` since #30.
- [ ] Data handling is stated as the code does it: the text of typed notes and the text recognised in photos and screenshots is sent, with two dates; images never are.
- [ ] The Status section and the emulator table are true: what runs on the emulator (notes, demo history, the digest with a key), what needs the phone (text recognition in photos and screenshots), what is simulated (calls and messages, the mock history, the system model).
- [ ] The commands for a new machine lead to the organisers' setup prompt, which patches `devecocli`. (Review finding from #25.)
- [ ] `AI_WORKFLOW.md`: the work log has T-005 and the follow-up #31; the disclosure says the first runs against the real model passed on the Pura 70 on 2026-11-29 (report T-005); the review numbers include #30 and #31.
- [ ] `docs/demo-script.md` is walked through once against the screens described in reports T-003, T-004 and T-005. Steps that no longer match are corrected.
- [ ] Checked on: review only. Ask @Vladis1uV to confirm the gesture and the emulator table on the pull request.

## Out of scope
The result of T-104: add it only if T-104 is merged before this task's pull request is
opened. Changes to code.

## Pointers
Reports T-005, T-106, T-304 and T-305 ("Needs from others", "Notes for the orchestrator").
Checkpoint CP-03.
