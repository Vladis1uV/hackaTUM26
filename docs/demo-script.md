# Demo script

The two-minute demo, written before the features exist so every track builds toward the
same recording. The steps and what is real or simulated come from
[`orchestration/SPEC.md`](../orchestration/SPEC.md). Everything marked **proposed** is a
suggestion by the author of this file and is the team's to confirm or change; see
"Open points" at the end.

The screens named here do not exist yet (tasks T-001 and T-002). "On screen" says what
must be visible, not how it looks.

## Rules for the recording

They follow from the organisers' judging criteria for the demonstration:

- Show the app running, on the phone. Text recognition is not available on the emulator
  (`orchestration/PLATFORM_FACTS.md`), so the photo step needs the device.
- Every simulated part carries its label on screen at the moment it is shown, and is named
  aloud once.
- One uncut take if possible. If waiting time is cut or sped up, the recording says so on
  screen.
- No API key on screen at any time. It is entered before the recording starts.

## Before recording

- [ ] The build from `main` is installed on the phone and the OpenAI API key is saved on
      the hidden "Demo setup" screen (README, "Demo setup: the model key"; how to reach
      the screen is added there with task T-005).
- [ ] The phone is online. A second network (a hotspot from another phone) is ready.
- [ ] Notifications and calendar access: decide whether the permission dialogs are part of
      the take. If not, grant them in a rehearsal run first.
- [ ] The inbox is empty except for the demo history, and the system calendar has no entry
      left over from a rehearsal.
- [ ] The props below are at hand. The screenshot is already in the phone's gallery.
- [ ] One full rehearsal was run on the same network, and the duration of the night run
      was measured.
- [ ] A backup take of the complete flow exists (see "Fallbacks").

## Steps

Times are targets for a two-minute recording.

| # | Time | On screen | Said | Real or simulated |
| --- | --- | --- | --- | --- |
| 0 | 0:00-0:10 | The app's first screen. | "During the day you save things you do not want to forget: a poster, a screenshot, a quick note. This phone sleeps on it: overnight it works through what you saved, and in the morning it tells you what stands out." | - |
| 1 | 0:10-0:25 | The mock user's history is already loaded and visibly labelled as demo data. | "To know what is unusual, the phone needs to know what is usual. For the demo that history belongs to a mock user. It is artificial and labelled as demo data." | **Simulated:** the history. |
| 2a | 0:25-0:40 | The user photographs the poster in the app. The recognised text appears as a new saved item. | "I photograph a poster. The text is read on the device by Core Vision Kit. The photo never leaves the phone." | **Real:** on-device text recognition. |
| 2b | 0:40-0:50 | The user picks the screenshot through the system photo picker. A second saved item appears. | "A screenshot of a post, picked through the system picker. The app has no access to the gallery." | **Real:** picker and text recognition. |
| 2c | 0:50-1:00 | The user types the note. A third saved item appears. | "And a quick note." | **Real.** |
| 3 | 1:00-1:20 | The user taps the night-run button, which is labelled as a simulation. Progress is shown per item. | "Now it is night. In the product this would run overnight; here a button stands in for the night, and it says so. Each item's text goes to a cloud model: the text recognised in a photo or the note as typed, with the day it was saved and today's date. The photos themselves are not uploaded. That model stands in for one that would live in the operating system." | **Simulated:** the overnight trigger. **Real:** understanding the text, by a cloud model. |
| 4 | 1:20-1:45 | The morning digest: suggestions with title, date and place, the unusual items first. One suggestion comes from the simulated call source and is labelled as simulated. | "Good morning. The unusual things come first, each with the reason it stands out. This one is a missed call. Ordinary apps cannot read the call history, so this source is simulated and labelled." | **Real:** the rarity rule over the stored history. **Simulated:** the call source and the history it is compared with. |
| 5 | 1:45-2:00 | The user accepts the event. The system calendar is opened and shows the event with its reminder. | "I accept the concert. It is now in the system calendar with a reminder, through Calendar Kit. Real and on the device: text recognition, the rarity rule, the calendar. Real, but in the cloud: understanding the text. Simulated and labelled: the history, the calls, the night." | **Real:** Calendar Kit event with reminder. |

Step 5 ends on the calendar entry, not on the app: the result outside the app is the proof.

## Props

All four are **proposed**. The first two reuse texts written for the extraction tests
(task T-102), so what is shown in the demo is also what the tests cover. All names are
invented.

| Prop | What | Details |
| --- | --- | --- |
| Poster | A printed A4 concert poster in English | "The Paper Lanterns", Fri 11 Dec 2026, 20:00, Old Tram Depot, Mill Lane 3. Text as in fixture `poster-en-concert`. Large type, high contrast, matte paper against glare. |
| Screenshot | An image of a social media post announcing an event, stored in the phone's gallery beforehand | "Routesetting Jam", Thursday 3 December, from 18:00, Kletterkeller Nord, Halle 2. Text as in fixture `social-post-event-screenshot`. A mock-up made by the team, not a capture of a real account. |
| Note | Typed in the app during the demo | "renew passport - appointment at the citizens' office 8 December 10:15". Short enough to type in ten seconds, and unlike anything in the mock history. |
| Mock history | The artificial history of the mock user (task T-202) | It must hold enough everyday items that the demo's captures can be ranked against it, at least one of the three captures must clearly stand out, and the contact of the simulated missed call (task T-203) must be someone the mock user usually calls back. Every item is marked as demo data. |

The dates lie after the hackathon weekend, so the suggestions are actionable when the demo
is recorded. If the recording moves, the dates on the props move with it.

## Fallbacks

For every step that depends on the network or the model, and for the one step that
depends on the device's camera.

| Step | Depends on | If it fails | Fallback |
| --- | --- | --- | --- |
| 2a | Camera, light, on-device text recognition | No text or wrong text is recognised | Pick a photo of the same poster, taken beforehand in good light, through the system photo picker. Still real recognition on the device. |
| 2b | On-device text recognition | No text is recognised | Use a second prepared screenshot with larger type. |
| 3 | Network and the cloud model | An item fails: timeout, rate limit, no connection | First: retry the failed item in the app (a failed item shows its error and can be retried). Second: switch the phone to the hotspot and retry. Third: stop, and use the backup take. |
| 3 | The model's answer | An item is understood wrongly, for example a wrong date | Do not hide it. Dismiss that suggestion in step 4 and accept another; say that suggestions are checked by the user before anything reaches the calendar. |
| 4 | The result of step 3 | The digest is empty because step 3 failed entirely | The backup take. |
| 5 | Nothing on the network; the suggestion must have a date | The accepted item has no usable date | Accept the poster's suggestion; its date is printed in full. |

**Backup take.** Before the final recording, record the complete flow once on the same
phone when the network is good. If the live attempt fails at step 3 or 4, the backup take
is submitted instead. It is a real run of the same build, not a mock-up.

No offline substitute for the model exists in the app, and this script does not assume
one. Whether text recognition falls back to the cloud model on the emulator is an open
decision in the spec.

## Open points

For the team; none is decided by this file.

- The props above, the wording of the spoken text, and whether the text is spoken live or
  added as a voice-over.
- Whether the permission dialogs (calendar, notifications) are shown in the take.
- Whether the digest notification (task T-201) appears in the demo; the spec's scenario
  does not include it.
- The open decisions in the spec that would change the demo: the app name, a home-screen
  card for the digest, input through the system share sheet.
- How long the night run takes with four items. If it exceeds the twenty seconds planned
  for step 3, either the step is shortened in the edit with an on-screen note, or fewer
  items are used.
