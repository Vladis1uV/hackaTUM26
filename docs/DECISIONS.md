# Decisions log

One line per decision that affects more than one area. Newest on top.
Format: `YYYY-MM-DD HH:MM — <decision> — <why> (<who/PR>)`

- 2026-11-28 — Final: the cloud model is an OpenAI model called with an API key. This replaces both earlier plans (the Anthropic API and a model hosted by the team). The key is entered on the phone and stored on the device only. Only recognised text is sent, never the image; that text goes to OpenAI, a third party, and the app and the documents say so. The cloud model still stands in for a model that would live in the OS — one working path before the deadline instead of running a server (team)
- 2026-11-28 — (Superseded for the choice of model by the OpenAI decision above; "text only" stands.) Only recognised text leaves the phone, never the image; the model that interprets it is a lighter open model hosted by the team, not the Anthropic API — keeps on-device recognition as the platform part and keeps saved content away from a third party (team, report T-002)
- 2026-11-28 — Finished task files move to `orchestration/tasks/done/` at each checkpoint instead of being deleted — the folder shows open work only, and the files stay as part of the AI workflow record (CP-02)
- 2026-11-28 — An inbox file that cannot be read is set aside, never overwritten; the reader accepts every source and status in the model — found in review of T-001 and T-302, a failed load followed by a save lost the inbox (CP-02, T-204)
- 2026-11-28 — Tasks are assigned by capability, not by track: Vladis1uV has the phone and emulator, TalaMoana and Arsen1y24 can build, Ush1su has no toolchain and takes fixtures, documentation and the demo script — a task must go to someone who can run what it needs (team)
- 2026-11-28 — The phone stays with Vladis1uV, who owns every task that needs it (ui track, T-200) and runs device checks on others' PRs; Ush1su takes the conductor track — one device for four people (team)
- 2026-11-28 — Scope is four features: text from photos, screenshots, missed calls and messages, notes that stand out; calls and messages are a simulated source; "stands out" is simple rarity against a mock user's artificial history — real call history and the gallery are closed to ordinary apps, and there is no real history to learn from in a demo (team)
- 2026-11-28 — Four tracks (ui, understanding, actions, conductor) with path ownership in AGENTS.md; shared files change only in conductor tasks — lets four agents work at once without conflicts (orchestration setup PR)
- 2026-11-28 — Reminders go through Calendar Kit events, not agent reminders — agent reminders are closed to ordinary apps on phones, confirmed on the Pura 70 (PR #1)
- 2026-11-28 — The API key is entered in the app and stored in device preferences; backup is limited to the files directories — keeps the key out of the repository, the package and system backups (PR #1)
- 2026-11-28 — A cloud model interprets the recognised text, presented as a stand-in for a future OS-level model — no on-device language model is available to phone apps; agreed with the organisers (team)
- 2026-11-28 — Idea: "the phone that sleeps on it", lead theme Intelligence; cross-device ideas dropped — the second device is only available at the organisers' desk and distributed APIs need a shared account (team)
