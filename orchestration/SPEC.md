# Spec

Status: draft by the orchestrator. Items under "Open decisions" belong to the team.

## Idea

**The phone that sleeps on it.** During the day a person saves things they do not want to
forget: a photo of a poster, a screenshot, a quick note. Overnight the phone works through
what was saved, and in the morning it shows a short digest of suggestions, for example
"you saved a concert on Friday, add it to the calendar?".

Lead challenge theme: **Intelligence**.

## Features

| # | Input | How it gets in | Status |
| --- | --- | --- | --- |
| 1 | Text from photos: posters, labels, advertisements | photo taken in the app or picked by the user | real |
| 2 | Screenshots: events, social media posts | screenshot picked by the user | real |
| 3 | Missed calls and unanswered messages | call and message history | simulated source |
| 4 | Notes | written in the app | real |

The night run turns these into two kinds of items:

- **Tasks**: things to do soon, for example "call Mum back" or "do the homework". The
  morning shows the most important ones.
- **Plans**: things to do some time, for example a concert, a game, a recipe. They are kept
  in groups in a menu: Concerts, Films, Games, Cooking, Reading, Trips, Shopping, Sport,
  Learning, Other.

Every task and plan has two buttons: **Done** and **Remind later**.

## How the night run ranks

1. Everything saved since the last run is sent to the model in **one request**, together
   with what is known about the person (what they like, their routine, their weekend
   habits) and the titles of the items that are still open.
2. The model answers, for each saved text, with a task, a plan or nothing; a plan gets a
   group; each gets an importance from 0 to 1. It may also give open items a new importance.
3. The app keeps a rank per item: the model's importance plus what the person's answers
   added or took away.
   - **Done**: the item is gone.
   - **Remind later**: the rank goes up by 0.15 and the item is hidden until the next run.
   - **Shown and ignored** until the next run: the rank goes down by 0.1.
4. The morning shows at most **8** tasks in two lists: "From last night" (tasks of the last
   run with a rank of at least 0.6) and "Earlier" (tasks of older runs, by rank). When both
   have more than fit, "Earlier" keeps up to 3 places.
5. At most **30** plans are kept; the lowest ranked are dropped.

The numbers are constants in `entry/src/main/ets/model/Item.ets`.

## Demo scenario

1. The app starts with the mock user's profile, tasks and plans from earlier days (labelled
   as demo data). The morning lists and the plan groups are already filled.
2. The user photographs a poster, picks a screenshot and writes a note.
3. The user triggers the night run. In the demo this is a button labelled as a simulation
   of the overnight run. One model call ranks the day.
4. The morning shows the new important tasks in "From last night" and older ones in
   "Earlier"; the poster became a plan in Concerts. One task comes from the simulated call
   source.
5. The user taps Done on one task and Remind later on another, and adds a dated item to
   the system calendar.
6. A second night run: the reminded task is back and higher, an ignored one is lower.

## What is real and what is simulated

| Part | Status |
| --- | --- |
| Image input | real, from the gallery: **auto-watched** on the system build (emulator), **picked by hand** on the ordinary build (phone). On the phone the image never leaves the device; on the emulator it is sent to OpenAI for text recognition only |
| Text recognition from images | real on the phone (Core Vision Kit, on the device); real on the emulator through the **OpenAI model** (the emulator has no NPU), labelled on screen as read by the cloud model. Without a key the emulator falls back to the local stub, labelled as simulated |
| Understanding and ranking | real, an OpenAI model called with an API key, once per night run; it stands in for a model that would live in the OS. Sent: the saved text, the profile, the titles of open items. Never the image |
| Calendar event with reminder | real (Calendar Kit) |
| Rank changes from Done, Remind later and ignored | real, simple rules on the phone |
| The person's profile and earlier items | simulated: a mock user |
| Call and message history | simulated: ordinary apps cannot read it |
| Overnight trigger | simulated by a button in the demo |

Everything simulated is labelled as such in the UI, the README and the recording.

## Not building

- On the phone (ordinary app): reading the gallery automatically or reading call logs — restricted, not available. The phone build uses the manual picker.
- On the emulator (system app): the gallery is read automatically; the call log is readable but empty (no SIM), so calls stay simulated.
- Silencing or reordering other apps' notifications.
- Looking up schedules, prices or tickets on the web.
- Multi-device features.

## Open decisions

- App name and bundle id (working values: "Sleeping Phone", `com.hackatum26.sleepingphone`).
- Whether to add a home-screen card for the morning digest.
- Whether a dated item keeps "Add to calendar" next to Done and Remind later (planned: yes, it is the Calendar Kit part).
- Whether to accept images through the system share sheet.
- (Resolved 2026-11-29, changed the same day) Recognition on the emulator is done by the OpenAI model from the image (T-111); the local stub stays only for a missing key. On the phone it stays on the device.
- (Resolved 2026-11-29) Primary target is the Pura 90 emulator, system-signed; the Pura 70 runs the ordinary build for the jury's real-device requirement. One codebase, two builds.
