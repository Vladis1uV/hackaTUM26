# Hackathon Brief

The user owns the decisions recorded here. Filled in from
[`orchestration/SPEC.md`](orchestration/SPEC.md) (rewritten at checkpoint CP-05).

## Pitch

**User problem:** A phone sees a lot of a person's day: the posters and adverts they
photograph, the screenshots they take, the calls they get. It does not notice when something
is out of the ordinary *for that person*: a concert from someone who never goes to concerts,
or a missed call from the brother they always answer.

**Desired demonstration:** "PowerNap: the phone that notices what is unusual for you."
Overnight, a model inside the OS looks at the day against the person's last 30 days. In the
morning a home-screen widget shows only what stands out, each with one line on why, and a
button: Add to calendar, Look it up, or Call back. The person never has to open the app. The
step-by-step demo is in [`docs/demo-script.md`](docs/demo-script.md).

**Lead challenge theme:** Intelligence

**Distinctive platform capability:**
- a system app on the emulator that reads the gallery by itself (`photoAccessHelper`
  change notifications) and reads and writes the system call log;
- a Form Kit home-screen widget;
- Calendar Kit events.

## Target

- Platform: HarmonyOS
- API level: 20 (target and minimum)
- Device type: phone
- Validation target: DevEco emulator "Pura 90", HarmonyOS 6.1.1 (API 24), with the
  system-signed build. The retail Pura 70 cannot run a system app.
  - Risk: the challenge asks for a real device.
  - Open: settling this with the organisers.

## Intended user flow

1. Demo setup: the demo month of texts and the demo calls are loaded (labelled as demo data).
2. A poster photo and a screenshot land in the gallery. The app is not opened; their text is
   read by itself.
3. A missed call from the brother is in the call log.
4. "Run night now" stands in for the overnight run.
5. The widget shows the poster ("unusual for you", Add to calendar, Look it up) and "Call your
   brother back".
6. Add to calendar creates the event; Call back opens the Phone app with the number; Dismiss
   removes a suggestion.

## Acceptance checks

- [ ] New gallery images become captures with their text, without opening the app.
- [ ] The night run returns suggestions only for what stands out, each with a reason.
- [ ] The widget shows them, with the buttons their fields allow.
- [ ] Add to calendar puts an event into the system calendar.
- [ ] Call back opens the Phone app with the number.
- [ ] Look it up opens a web search.
- [ ] Everything simulated is labelled as such in the UI, the README and the recording.

## Scope boundaries

- In scope: photos, screenshots, calls; judged against the person's last 30 days.
- Out of scope: notes, plans, task lists, messages, looking up prices or tickets (Look it up
  only opens a search), multi-device features, the phone build.
- Mocked or simulated behavior:
  - The 30-day history of texts: an invented person's month, labelled as demo data.
  - The calls in the call log: written by Demo setup, because the emulator cannot place calls.
    The path that reads them is real.
  - The overnight trigger: a button.
  - The system model: an OpenAI model in the cloud stands in for it.

## Open decisions

- The real-device question, with the organisers.

## First-minute narrative

See [`docs/demo-script.md`](docs/demo-script.md).
