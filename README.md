# PowerNap

**The phone that notices what is unusual for you.** A HarmonyOS app built at hackaTUM 2026
for the Huawei challenge "Imagine What's NEXT". Lead theme: Intelligence.

## What it is

The premise: Huawei can put a small language model into the OS. Such a model can keep a
month of what a person has seen and done (the text in their photos and screenshots, their
calls) and notice what departs from it. PowerNap shows that idea on the emulator, with an
OpenAI model standing in for the system model.

- **During the day** the person does nothing special. A new photo or screenshot that lands in
  the gallery is picked up by itself, and its text is read.
- **At night** one model call gets the day's images and calls, together with the person's
  last 30 days, and returns only what stands out *for this person*. Each suggestion comes with
  one line on why, for example "You never save concerts, and this one is on Friday" or "You
  answer almost every call from your brother; this one you missed".
- **In the morning** the suggestions are on a **home-screen widget**. The person does not have
  to open the app.

| # | Input | How it gets in | What the widget offers |
| --- | --- | --- | --- |
| 1 | Photos: posters, labels, adverts | a new image in the gallery, picked up by itself | **Add to calendar** (when there is a date), **Look it up** (a web search) |
| 2 | Screenshots: events, posts, products | the same | the same |
| 3 | Calls | the system call log | **Call back**, for a missed or rejected call from someone the person usually answers |

Every suggestion also has **Dismiss**. Notes, plans and task lists were removed at checkpoint
CP-05 ([`orchestration/checkpoints/CP-05.md`](orchestration/checkpoints/CP-05.md)).

## The target: the DevEco emulator, as a system app

The gallery and the call log can be read only by a **system app**. A system app installs only
on the DevEco emulator, not on a retail phone. So the emulator is the only target:

| What | Version |
| --- | --- |
| Emulator | DevEco Studio Emulator "Pura 90", image `HarmonyOS-6.1.1/phone_all_arm` (HarmonyOS 6.1.1, API 24) |
| App API level | `targetSdkVersion` and `compatibleSdkVersion` `6.0.0(20)` (`build-profile.json5`) |
| DevEco Studio | 6.1.1.280 (macOS) |
| DevEco CLI | `devecocli` 1.3.12 |
| Signing helper | `skills/ohos-system-app-dev/scripts/system-app-sign.mjs` from the organisers' challenge repository |
| OpenAI API key | entered once in the hidden Demo setup; never in the repository or the package |

The project has no third-party runtime dependencies.

## Build, sign, install and launch

```bash
git clone https://github.com/Vladis1uV/hackaTUM26.git
cd hackaTUM26
devecocli emulator start "Pura 90"     # or start it from DevEco Studio's Device Manager
node scripts/system-run.mjs --serial 127.0.0.1:5555 --challenge-repo <path to hackatum2026-challenge>
```

The script builds with `SLEEPINGPHONE_SYSTEM_BUILD=1` (which adds the gallery and call-log
permissions to the module), signs the HAP as a system app at `system_core`, installs it,
checks `isSystemApp: true` and launches it. Details and the same steps by hand:
[`docs/build-system-app.md`](docs/build-system-app.md).

Notes:

- Do not run `devecocli update`: the organisers' setup patches version 1.3.12.
- `9568332 install sign info inconsistent` means an ordinary-signed build is installed. Remove
  it with `hdc -t 127.0.0.1:5555 uninstall com.hackatum26.sleepingphone`. This deletes the
  app's data.
- A plain `devecocli build` still produces an ordinary HAP. It installs, but it cannot read the
  gallery or the call log, so it has no input.
- Never commit the `signingConfigs` block that DevEco Studio writes into `build-profile.json5`.

## Demo setup

The app has no key field in its normal screens, because the model stands in for one inside the
OS. On Home, **hold the app's name at the top for 1.5 seconds** to open the hidden **Demo
setup**:

| Control | What it does |
| --- | --- |
| OpenAI API key | stored in device preferences only, left out of backups, sent only to OpenAI; only the last four characters are shown |
| Load / Remove demo month | 30 days of texts of an invented person, marked as demo data |
| Add / Remove demo calls | a month of calls written into the system call log (Mom, the team lead Lena, the brother, unknown numbers), marked so only these rows are removed |
| Missed call from Brother now | one missed call, for the night run to find |
| Run night now (simulation) | the night run, now instead of overnight; refreshes the widget |
| Start the night over | clears all suggestions, so the next run looks at every image and call again |

Add the widget from the app icon's widget menu ("Unusual today", sizes 2×4 and 4×4). A
reinstall can remove a placed widget; place it again.

## What the app screens show

- **Home:** the photos and screenshots saved so far with the text read from each, and today's
  calls from the call log.
- **Detail:** one image in full with its text.
- **Widget buttons:** Dismiss is handled by the widget itself. Add to calendar, Look it up and
  Call back open the app for a moment, which then creates the calendar event (Calendar Kit),
  opens a Bing search in the browser, or opens the Phone app with the number on the dial pad.

The suggestions are shown only on the widget; the app has no list of them yet.

## What is real and what is simulated

| Part | Status |
| --- | --- |
| Gallery input | real: the app watches the gallery (`photoAccessHelper.registerChange`) and catches up on images added while it was closed |
| Text recognition | real, by the OpenAI model from the image (the emulator has no on-device OCR); without a key a local stub, labelled as simulated |
| Judging what is unusual | real: one OpenAI model call per night, standing in for a model in the OS |
| Calls | real reading of the system call log; the calls in it are **demo data written by Demo setup**, because the emulator cannot place calls |
| 30-day history of texts | **simulated:** the demo month of an invented person |
| Overnight trigger | **simulated:** the "Run night now" button; there is no scheduled job |
| Calendar event | real (Calendar Kit) |
| Widget | real (a form extension of the app) |

Demo data is labelled as such in the app and on the widget.

## Architecture

One module, `entry`. Paths are under `entry/src/main/ets/`.

| Part | Files | Role |
| --- | --- | --- |
| Model | `model/Capture.ets`, `Calls.ets`, `History.ets`, `Night.ets`, `Recognizer.ets` | the types; `Night.ets` has `Suggestion` and the constants `UNUSUAL_THRESHOLD` (0.5), `WIDGET_LIMIT`, `HISTORY_DAYS` (30) |
| Storage | `data/CaptureStore.ets`, `HistoryStore.ets`, `SuggestionStore.ets`, `Settings.ets` | JSON files in the app sandbox (written to a temporary file and renamed); the key in preferences |
| Input | `services/actions/GalleryWatcher.ets`, `GalleryIngest.ets`, `CallLog.ets` | new gallery images become captures; the call log is read (30 days, per-caller stats) and the demo calls are written |
| Understanding | `services/understanding/` | `OpenAiVisionRecognizer` reads the text of an image; `OpenAiNightJudge` with `NightPrompt` makes the night call; answers are checked against a strict JSON schema |
| Night | `services/actions/NightRun.ets`, `NightPlan.ets` | collects what was not sent yet, makes the call, stores the suggestions, refreshes the widget |
| Widget | `formability/SuggestionFormAbility.ets`, `widget/` | the card (`widget/pages/SuggestionCard.ets`), its data, and the request that hands a button to the app |
| UI | `pages/Index.ets`, `CaptureDetailPage.ets`, `DemoSetupPage.ets` | Home, detail, Demo setup; Home also carries out widget buttons |

```text
day:    gallery image --GalleryWatcher--> Capture --OpenAiVisionRecognizer--> text
night:  today's captures + today's calls (CallLog) + 30-day texts and caller stats
          --OpenAiNightJudge (one call)--> Suggestions --> SuggestionStore --> widget
widget: Add to calendar --> Calendar Kit event      Look it up --> browser search
        Call back --> Phone app with the number     Dismiss --> gone
```

Design points:

- **What leaves the device** (all to OpenAI, a third party; Demo setup says so):
  - during the day, each new gallery image, scaled to at most 1600 px, to read its text;
  - at night, once: the text of the day's images; the day's calls with name, number, time and
    whether they were answered; the last 30 days of texts and per-caller call counts.

  The request sets `store: false`. The API key goes only to OpenAI.
- **The model never writes a URL.** It gives a search query, and the app builds the link.
- **Wrong model output** never becomes a suggestion. The answer must match the schema, and
  dates are checked as real local date-times; a past event is dropped.
- **A failed night run** stores nothing, and the items are sent again in the next run.
- **Permissions:**
  - in `module.json5`: `INTERNET`, `READ_CALENDAR`, `WRITE_CALENDAR`;
  - added for the system build only (`entry/hvigorfile.ts`): `READ_IMAGEVIDEO`,
    `READ_CALL_LOG`, `WRITE_CALL_LOG` and `GRANT_SENSITIVE_PERMISSIONS`. The app grants itself
    the call-log permissions, because the user dialog refuses them.

## AI

- **In the product:** an OpenAI model (`gpt-6-luna`, Responses API, strict structured output)
  reads the text in images and judges the day against the month. See
  [`AI_WORKFLOW.md`](AI_WORKFLOW.md), "AI feature disclosure".
- **In development:** coding agents (Claude Code) did the implementation; the record is in
  [`AI_WORKFLOW.md`](AI_WORKFLOW.md) and [`orchestration/`](orchestration/README.md).

## Platform feedback

### Problems

| Area | What we hit | What we did |
| --- | --- | --- |
| Restricted data | The gallery (`READ_IMAGEVIDEO`) and the call log are closed to ordinary apps; the gallery permission needs an AppGallery review of about three working days | System-signed build on the emulator |
| Real device | A dev-signed system app does not install on a retail phone (Pura 70), and an ordinary app that only requests `READ_IMAGEVIDEO` is refused at install (`9568289`) | Emulator only; the permission is added only for the system build |
| Call log | The user dialog refuses `READ_CALL_LOG`; the call-log DataShare and the permission self-grant are not in the public SDK typings | Self-grant with `GRANT_SENSITIVE_PERMISSIONS` at `system_core`, called untyped |
| Call log | The emulator cannot place calls; calls we write show in the Phone app with the date 1970/1/1 | Demo calls written by Demo setup and labelled |
| Emulator | No Core Vision Kit and no Natural Language Kit (`canIUse` is false) | The OpenAI model reads the text |
| Emulator | `call.makeCall` reports success but shows nothing | Start the Phone app (`com.ohos.contacts`) with a `tel:` URI |
| Widget | An app started from a widget tap before the tapped app is in front ends up behind it | Start the browser or the Phone app about 0.9 s later |
| Widget | A reinstall can remove a placed widget | Place it again after installing |
| Emulator network | Slow (a ping took about 9 s); pages in the browser loaded slowly or blank | Keep the demo's network steps short |
| Natural Language Kit | On the phone, entity extraction missed dates and places in English text | Understanding by a cloud model |
| Reminders | Agent reminders (`reminderAgentManager`) fail for an ordinary app | Calendar Kit events |
| Signing | Per developer, tied to the bundle name; `devecocli signature generate` does not work outside mainland China | Signing material from DevEco Studio, kept out of git |
| DevEco CLI | `devecocli ui click` and `swipe` were unreliable on the launcher | `hdc shell uitest uiInput` |
| DevEco CLI | `devecocli ui longclick` presses for 1000 ms by default | `--duration 2000` for the 1.5 s gesture |
| Build | hvigor does not compile an `.ets` file that nothing imports, so a broken new file still builds | Import it before relying on the build |
| Unit tests | `hvigorw test` exits with 0 when a test fails | `scripts/unit-test.mjs` reads the result file |
| ArkTS | No untyped object literals and no structural typing | JSON bodies built as text; explicit `implements` |

### What worked well

- System-signing with the public SDK development identity: the emulator accepts the app as a
  system app, with no Huawei account.
- `photoAccessHelper.registerChange` reports a new photo or screenshot immediately.
- Writing and reading the system call log through DataShare.
- The Form Kit widget with `postCardAction`, and Calendar Kit from an ordinary app.
- `devecocli` and `hdc` let an agent build, install, launch, read logs and drive the UI from the
  command line; `devecocli docs search` let ideas be checked against the documentation first.

## Repository map

| Path | Content |
| --- | --- |
| `entry/` | the app module |
| `scripts/system-run.mjs` | build, system-sign, install and launch on the emulator |
| `docs/` | the system build, the demo script, the decisions log |
| `orchestration/` | spec, contracts, platform facts, tasks, reports, checkpoints |
| `AI_WORKFLOW.md` | how AI was used, and the AI feature of the product |
| `HACKATHON_BRIEF.md` | the brief |
| `AGENTS.md` | rules for agents working in this repository |
| `hackathon-resources/` | the organisers' guides, unchanged |
