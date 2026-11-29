# Spec

Status: rewritten at CP-05 (2026-11-29), brought to the code on `main` after PR #66. Items under
"Open decisions" belong to the team. The app is called **PowerNap**.

## Idea

**The phone that notices what is unusual for you.** A small language model inside the OS
keeps a month of what the person has seen and done: the text in their photos and screenshots,
and their calls. Overnight it looks at the new day against that month and points out what
departs from it, without the person opening any app. Suggestions appear in a home-screen
widget that looks like part of the system.

In the demo an OpenAI model stands in for the system model.

Lead challenge theme: **Intelligence**.

## Features

| # | Input | How it gets in | What can come out |
| --- | --- | --- | --- |
| 1 | Photos: posters, labels, advertisements | a new image in the gallery, picked up by itself | Add to calendar (when there is a date), Look it up (a search link) |
| 2 | Screenshots: events, posts, products | the same; a screenshot is told apart by its album or file name | the same |
| 3 | Calls | the system call log | Call back, for a missed or rejected call from someone the person normally answers |

Each suggestion says in one line **why it is unusual for this person**, for example "You rarely
go to concerts, and this one is on your free Saturday" or "You answer 9 of 10 calls from Mom;
this one you missed".

Nothing else: no notes, no plans, no task lists.

## How it works

1. **Day.** A new gallery image becomes a capture; its text is read by the cloud model
   (T-111). Nothing is shown yet.
2. **Night.** One model call gets:
   - the day's captures (source, time, text);
   - the day's calls from the call log (who, when, missed / rejected / answered);
   - the person's last 30 days: earlier texts, and per caller how many calls there were and
     how many were answered.
3. The model returns suggestions only for what stands out. Each has a title, a reason, an
   "unusual" score from 0 to 1, and optionally a date, a place and a search query.
4. The widget shows every open suggestion from the threshold, most unusual first, and scrolls.
   The app has no list of suggestions yet; its Home shows the saved images and today's calls.
5. Buttons: **Add to calendar** (when there is a date), **Look it up** (when there is a query;
   opens a Bing search for it), **Call back** (for a call), and **Dismiss** on every suggestion.

Thresholds and limits are constants in `model/Night.ets`.

## Demo scenario

1. The emulator starts with the demo month already in place (labelled as demo data): a month
   of texts and a month of calls in the system call log.
2. A poster photo and a screenshot are added to the gallery. The app is not opened.
3. The demo calls have today a missed call from Mom and a rejected call from an unknown number;
   "Missed call from Brother now" in Demo setup adds a missed call from the brother, who is always
   answered.
4. "Run night now" in the hidden Demo setup stands in for the overnight run.
5. The widget on the home screen shows: the concert poster ("unusual for you", Add to calendar,
   Look it up) and "Call back" for the brother ("you normally answer him"). The unknown number
   gives nothing.
6. Add to calendar creates the event; Call back opens the Phone app with the number; Look it up
   opens the search; Dismiss removes a suggestion.

## What is real and what is simulated

| Part | Status |
| --- | --- |
| Image input | real: the gallery is watched by the app, which runs as a system app on the emulator |
| Text recognition | real, by the OpenAI model from the image (the emulator has no on-device OCR); without a key a local stub, labelled as simulated |
| Judging what is unusual | real, one OpenAI model call per night, standing in for a small model in the OS. Sent: the day's texts and calls, the 30-day history of texts and call counts |
| Calls | real reading of the system call log; the calls in it are **demo data written by our Demo setup**, because the emulator cannot place calls |
| The 30-day history of texts | simulated: a mock month |
| Overnight trigger | a button in Demo setup; no scheduled job (decided at T-604). The gallery is caught up when the app opens and before each run |
| Calendar event | real (Calendar Kit); verified on the emulator |
| Widget | real (a service widget of our app), styled like a system card |

Everything simulated is labelled as such in the app, the README and the recording.

## Not building

- Notes, plans, task lists, ranks, morning lists.
- The phone build: the Pura 70 cannot run a system app, so the gallery and the call log are closed
  there.
- Messages.
- Looking up schedules, prices or tickets: Look it up only opens a search.
- Multi-device features.

## Open decisions

- The real-device question, with the organisers (CP-05, Risk 1).

Decided since CP-05: the app is **PowerNap** (the bundle stays `com.hackatum26.sleepingphone`);
the widget scrolls through every open suggestion instead of showing three.
