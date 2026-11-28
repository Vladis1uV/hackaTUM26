# Spec

Status: draft by the orchestrator. Items under "Open decisions" belong to the team.

## Idea

**The phone that sleeps on it.** During the day a person saves things they do not want to
forget: a photo of a poster, a screenshot, a quick note. Overnight the phone works through
what was saved, and in the morning it shows a short digest of suggestions, for example
"you saved a concert on Friday, add it to the calendar?".

Lead challenge theme: **Intelligence**.

## Demo scenario

1. The user photographs an event poster inside the app, or picks a screenshot.
2. The user adds a quick note.
3. The user triggers the night run. In the demo this is a button labelled as a simulation
   of the overnight run.
4. The morning digest lists one suggestion per saved item.
5. The user accepts the event; it appears in the system calendar with a reminder.

## What is real and what is simulated

| Part | Status |
| --- | --- |
| Text recognition from the photo | real, on the device (Core Vision Kit) |
| Understanding the text | real, cloud model; stands in for a model that would live in the OS |
| Calendar event with reminder | real (Calendar Kit) |
| Overnight trigger | simulated by a button in the demo |

Everything simulated is labelled as such in the UI, the README and the recording.

## Not building

- Reading the gallery, screenshots or other apps' notes automatically: closed to ordinary apps.
- Silencing or reordering other apps' notifications.
- Looking up schedules, prices or tickets on the web.
- Multi-device features.

## Open decisions

- App name and bundle id (working values: "Sleeping Phone", `com.hackatum26.sleepingphone`).
- Whether to add a home-screen card for the morning digest.
- Whether to accept images through the system share sheet.
- Whether to show a simulated "system attention signal" source, and how to present its privacy story.
- Whether text recognition falls back to the cloud model on the emulator.
