# Hackathon Brief

The user owns the decisions recorded here. Unresolved fields may remain blank; do not ask the user to complete them until the current work depends on them.

Filled in from [`orchestration/SPEC.md`](orchestration/SPEC.md), which is still a draft by the orchestrator. Where the spec is silent, the field says "open".

## Pitch

**User problem:** During the day a person saves things they do not want to forget: a photo of a poster, a screenshot, a quick note.

**Desired demonstration:** "The phone that sleeps on it." Overnight the phone works through what was saved, compares it with what is usual for the person, and in the morning shows a short digest of suggestions with the unusual items first, for example "you saved a concert on Friday, add it to the calendar?". The step-by-step demo is in [`docs/demo-script.md`](docs/demo-script.md).

**Lead challenge theme:** Intelligence

**Distinctive platform capability:** On-device text recognition from photos and screenshots (Core Vision Kit), and a system calendar event with a reminder (Calendar Kit).

## Target

- Platform: HarmonyOS
- API level: 20 (target and minimum)
- Device type: phone
- Validation target: HUAWEI Pura 70, HarmonyOS 6.0.0, API 20. Text recognition is not available on the emulator, so the photo path needs the device. Emulator name and version: open.

## Intended user flow

The demo scenario of the spec:

1. The app starts with the mock user's history already loaded (labelled as demo data).
2. The user photographs a poster, picks a screenshot and writes a note.
3. The user triggers the night run. In the demo this is a button labelled as a simulation of the overnight run.
4. The morning digest lists the suggestions, with the unusual items first; one comes from the simulated call source.
5. The user accepts an event; it appears in the system calendar with a reminder.

## Acceptance checks

Each step of the flow above, as something that can be observed:

- [ ] The mock user's history is loaded at start and labelled as demo data.
- [ ] A photographed poster, a picked screenshot and a typed note are each saved; text in the photo and the screenshot is recognised on the device.
- [ ] The night run starts from a button labelled as a simulation.
- [ ] The morning digest lists suggestions with the unusual items first, and one of them comes from the simulated call source, labelled as simulated.
- [ ] Accepting an event puts it into the system calendar with a reminder.
- [ ] Everything simulated is labelled as such in the UI, the README and the recording.

## Scope boundaries

- In scope:
  - Text from photos: posters, labels, advertisements (photo taken in the app or picked by the user).
  - Screenshots: events, social media posts (screenshot picked or shared by the user).
  - Missed calls and unanswered messages: call back or reply (simulated source).
  - Reminder of notes that stand out (notes written in the app).
  - "Stands out" is decided by simple rarity against the person's history.
- Out of scope:
  - Reading the gallery, screenshots or other apps' notes automatically: needs a restricted permission (about three working days of review).
  - Reading real call logs or messages: restricted for ordinary apps.
  - Silencing or reordering other apps' notifications.
  - Looking up schedules, prices or tickets on the web.
  - Multi-device features.
- Mocked or simulated behavior:
  - The person's history: a mock user with artificial history, loaded as labelled demo data.
  - Call and message history: ordinary apps cannot read it.
  - The overnight trigger: a button in the demo.
  - Understanding the text is real, but done by a cloud model that stands in for a model that would live in the OS.

## Open decisions

From the spec; they belong to the team.

- App name and bundle id (working values: "Sleeping Phone", `com.hackatum26.sleepingphone`).
- Whether to add a home-screen card for the morning digest.
- Whether to accept images through the system share sheet.
- Whether text recognition falls back to the cloud model on the emulator.

## First-minute narrative

Open. A draft of the spoken text, step by step, is in [`docs/demo-script.md`](docs/demo-script.md); it is a proposal until the team confirms it.
