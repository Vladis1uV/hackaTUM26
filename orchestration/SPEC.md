# Spec

Status: draft by the orchestrator. Items under "Open decisions" belong to the team.

## Idea

**The phone that sleeps on it.** During the day a person saves things they do not want to
forget: a photo of a poster, a screenshot, a quick note. Overnight the phone works through
what was saved, and in the morning it shows a short digest of suggestions, for example
"you saved a concert on Friday, add it to the calendar?".

Lead challenge theme: **Intelligence**.

## Features

The app works through what the person saved during the day, compares it with what is
usual for them, and suggests actions for what stands out.

| # | Feature | Input | Status |
| --- | --- | --- | --- |
| 1 | Text from photos: posters, labels, advertisements | photo taken in the app or picked by the user | real |
| 2 | Screenshots: events, social media posts | screenshot picked or shared by the user | real |
| 3 | Missed calls and unanswered messages: call back or reply | call and message history | simulated source |
| 4 | Reminder of notes that stand out | notes written in the app | real |

"Stands out" is decided by simple rarity against the person's history. For the demo the
history belongs to a mock user and is loaded as labelled demo data.

## Demo scenario

1. The app starts with the mock user's history already loaded (labelled as demo data).
2. The user photographs a poster, picks a screenshot and writes a note.
3. The user triggers the night run. In the demo this is a button labelled as a simulation
   of the overnight run.
4. The morning digest lists the suggestions, with the unusual items first; one comes from
   the simulated call source.
5. The user accepts an event; it appears in the system calendar with a reminder.

## What is real and what is simulated

| Part | Status |
| --- | --- |
| Text recognition from photos and screenshots | real, on the device (Core Vision Kit) |
| Understanding the text | real, an OpenAI model called with an API key; it stands in for a model that would live in the OS. Only recognised text is sent, never the image |
| Calendar event with reminder | real (Calendar Kit) |
| Rarity logic | real, simple rules over the stored history |
| The person's history | simulated: a mock user with artificial history |
| Call and message history | simulated: ordinary apps cannot read it |
| Overnight trigger | simulated by a button in the demo |

Everything simulated is labelled as such in the UI, the README and the recording.

## Not building

- Reading the gallery, screenshots or other apps' notes automatically: needs a restricted permission (about three working days of review).
- Reading real call logs or messages: restricted for ordinary apps.
- Silencing or reordering other apps' notifications.
- Looking up schedules, prices or tickets on the web.
- Multi-device features.

## Open decisions

- App name and bundle id (working values: "Sleeping Phone", `com.hackatum26.sleepingphone`).
- Whether to add a home-screen card for the morning digest.
- Whether to accept images through the system share sheet.
- Whether text recognition falls back to the cloud model on the emulator.
