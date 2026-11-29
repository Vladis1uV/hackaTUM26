# Demo script

The two-minute recording on the emulator. It follows [`orchestration/SPEC.md`](../orchestration/SPEC.md).
The wording of the narration is a proposal; the team decides it.

## Rules for the recording

- Show the app running on the DevEco emulator, with the system build.
- Every simulated part is labelled on screen when it is shown and named aloud once:
  - the demo month;
  - the demo calls;
  - the night button;
  - the cloud model standing in for the system model.
- No API key on screen at any time.
- If waiting time is cut, say so on screen. The emulator's network is slow, so the night run
  and the image reads may take a while.

## Before recording

- [ ] The emulator "Pura 90" runs the build from `main`, installed with
      `node scripts/system-run.mjs`.
- [ ] Demo setup (hold "PowerNap" at the top of Home for 1.5 s) has:
  - [ ] the key saved;
  - [ ] the demo month loaded;
  - [ ] the demo calls added.
- [ ] "Start the night over" was pressed, so no suggestion is left from a rehearsal.
- [ ] The calendar has no event left from a rehearsal.
- [ ] The widget "Unusual today" is placed on the home screen, at 4×4. Place it after the
      install, because a reinstall can remove it.
- [ ] The poster photo and the screenshot are ready to put into the gallery. Adding them in
      advance also works: the app catches up on images added while it was closed.
- [ ] One full rehearsal on the same network; the night run was timed.

## Steps

| # | On screen | Said | Real or simulated |
| --- | --- | --- | --- |
| 0 | The home screen with the widget: "Nothing unusual today" | "Your phone sees a lot of your day. Imagine a small model inside the OS that remembers a month of it and tells you only what is unusual for *you*." | - |
| 1 | Demo setup, briefly: demo month and demo calls loaded | "For the demo, the month is an invented person's: their photos and screenshots, and their calls. It is labelled as demo data." | **Simulated:** history and calls |
| 2 | A poster photo and a screenshot land in the gallery; Home shows them with their text | "I take a photo of a poster and a screenshot. I don't open anything: the phone picks them up and reads them. On the emulator the text is read by a cloud model, because it has no on-device OCR." | **Real:** gallery watch. **Real, in the cloud:** text reading |
| 3 | Demo setup: "Missed call from Brother now" | "My brother calls. I miss it. I answer him almost every time." | **Simulated:** the call, written into the real call log |
| 4 | "Run night now (simulation)" | "Now it's night. One call to the model gets today against my last 30 days. Here a button stands in for the night." | **Simulated:** trigger. **Real:** the model call |
| 5 | Home screen: the widget shows the poster and "Call your brother back", each with its reason | "In the morning, only what stands out, and why: I never go to concerts, and I always answer my brother." | **Real:** widget |
| 6 | Add to calendar, then the Calendar app with the event | "One tap, and it's in my calendar." | **Real:** Calendar Kit |
| 7 | Call back, then the Phone app with the number | "And one tap to call him back." | **Real** |
| 8 | Dismiss on what is left | "Anything I don't care about, I dismiss." | **Real** |

End on the calendar or the Phone app, outside our app: the result there is the proof.

## Fallbacks

| Step | If it fails | Fallback |
| --- | --- | --- |
| 2 | An image read fails (network) | The image stays in the inbox and is read again; or add the images before recording |
| 4 | The night run fails (network, rate limit) | "Start the night over" and run again; otherwise use the backup take |
| 5 | The widget is empty | Check that the widget was placed after the last install; run the night again |
| 6 | Look it up shows a blank page | Leave it out of the take: the emulator's network is slow |

**Backup take:** record the whole flow once when the network is good. It is a real run of the
same build.
