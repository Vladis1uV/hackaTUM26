# Sleeping Phone

**The phone that sleeps on it.** A HarmonyOS app built at hackaTUM 2026 for the Huawei
challenge "Imagine What's NEXT". Lead theme: Intelligence.

"Sleeping Phone" is a working name; the app name is still an open decision
([`orchestration/SPEC.md`](orchestration/SPEC.md)).

## What it is

During the day a person saves things they do not want to forget: a photo of a poster, a
screenshot, a quick note. Overnight the phone works through what was saved, compares it
with what is usual for that person, and in the morning shows a short digest of
suggestions with the unusual items first, for example "you saved a concert on Friday, add
it to the calendar?". An accepted suggestion becomes an event with a reminder in the
system calendar.

The four features, from the spec:

| # | Feature | Input |
| --- | --- | --- |
| 1 | Text from photos: posters, labels, advertisements | photo taken in the app or picked by the user |
| 2 | Screenshots: events, social media posts | screenshot picked or shared by the user |
| 3 | Missed calls and unanswered messages: call back or reply | simulated source |
| 4 | Reminder of notes that stand out | notes written in the app |

### Status

This README is extended as work lands. On `main` today:

- Present: the data model, inbox storage, API key storage, on-device text recognition,
  extraction by a cloud model, the calendar service and the digest step. They build, but
  no screen calls them yet.
- The app installs and launches on the phone and shows the scaffold page.
- In progress as tasks in [`orchestration/tasks/`](orchestration/tasks/README.md): the
  screens, the mock history and rarity rule, the simulated call source, the digest
  notification, unit tests.

## Requirements and versions

| What | Version | Notes |
| --- | --- | --- |
| Platform | HarmonyOS, API 20 | `targetSdkVersion` and `compatibleSdkVersion` are both `6.0.0(20)` in `build-profile.json5` |
| Device type | phone | `entry/src/main/module.json5` |
| DevEco Studio | 6.1.1.280 (macOS) | provides the SDK, hvigor, ohpm and hdc, and generates the signing material |
| DevEco CLI (`devecocli`) | 1.3.12 | npm package `@deveco/deveco-cli`; needs Node.js and npm |
| Test device | HUAWEI Pura 70, HarmonyOS 6.0.0, API 20 | the device the team verifies on |
| Emulator | DevEco Studio Emulator, phone image with API 20 or later | walked through on the image `HarmonyOS-6.1.1/phone_all_arm` (HarmonyOS 6.1.1, API 24), instance "Pura 9" |
| OpenAI API key | - | needed for the extraction step only; entered once on the hidden "Demo setup" screen, never in the repository or the package. See [Demo setup](#demo-setup-the-model-key) |

The project has no third-party runtime dependencies. The test libraries `@ohos/hypium`
1.0.25 and `@ohos/hamock` 1.0.0 are development dependencies (`oh-package.json5`).

## Build

```bash
git clone https://github.com/Vladis1uV/hackaTUM26.git
cd hackaTUM26

# once per machine
npm install -g @deveco/deveco-cli@1.3.12
devecocli -V        # 1.3.12

devecocli build
```

`devecocli build` runs `ohpm install` and the hvigor build. It finds DevEco Studio on its
own: with DevEco Studio in `/Applications` on macOS, nothing had to be added to `PATH`.

`devecocli` prints "New cli version ... available, run `devecocli update`" after most
commands. Ignore it (see below).

Do not run `devecocli update` and do not reinstall the package during the event: the
organisers' setup applies compatibility patches to version 1.3.12, and reinstalling
overwrites them. Rerun the organisers' setup prompt instead.

The `.hap` is written to `entry/build/default/outputs/default/`:
`entry-default-unsigned.hap` without signing material, and also `entry-default-signed.hap`
once signing is set up (next section). Only the signed one can be installed.

That is the **ordinary build**, for the phone. The emulator runs the **system build**, which
reads new gallery photos by itself; it is built, system-signed, installed and launched with
one command, `node scripts/system-run.mjs --challenge-repo <challenge clone>`. See
[`docs/build-system-app.md`](docs/build-system-app.md).

## Test

```bash
node scripts/unit-test.mjs
```

Runs the local unit tests under `entry/src/test/` on the development machine; no device or
emulator is needed. Run `devecocli build` once first: it installs the test libraries
(`ohpm install`), and without them the tests fail with `Failed to resolve OhmUrl` for
`@ohos/hypium`. The script exits non-zero when a test fails. Details in `AGENTS.md`,
"Unit tests".

## Sign

Signing is per developer. The repository contains no signing material, and
`build-profile.json5` is committed with an empty `signingConfigs` list.

1. Open the project in DevEco Studio.
2. File > Project Structure > Signing Configs: tick "Automatically generate signature" and
   sign in with a Huawei account when asked. DevEco Studio writes the local paths of the
   generated material (under `~/.ohos/config/` on macOS) into the `signingConfigs` block of
   `build-profile.json5`.
3. Never commit that block. If `build-profile.json5` shows as modified only because of
   signing, leave it out of the commit. Key and certificate files (`*.p12`, `*.p7b`,
   `*.cer`, `*.csr`) are ignored by `.gitignore`.

`devecocli signature generate` does not work outside mainland China (organisers' guide),
so DevEco Studio is the way to obtain signing material.

The bundle name `com.hackatum26.sleepingphone` is tied to the signing profile. It is a
working value; if it changes, every developer signs again.

## Install and launch

```bash
devecocli device list        # the phone or a running emulator must be listed
devecocli emulator list      # emulator instances and their names
devecocli emulator start "<name from emulator list>"
devecocli run                # build, install and launch
devecocli log                # HiLog and crash logs
```

`devecocli emulator start` needs the name of an instance; use one that
`devecocli emulator list` printed. If the list is empty, create an instance in DevEco
Studio's Device Manager. Starting the emulator binary directly stopped at a prompt to accept
Huawei's license agreement; starting from Device Manager worked. `devecocli emulator
license view` / `accept` exist for this but were not tried, and `devecocli emulator start`
was not tried because the emulator was already running. On the phone, enable developer
mode and USB debugging first.

`devecocli run` ends with `start ability successfully` and `Smoke: PASS` when the app is
installed and launched. `devecocli log --crash` prints `No crash logs found.` when the app
has not crashed.

If the target refuses the install with `9568332 install sign info inconsistent`, a build
with a different signature is already installed there. `devecocli run --uninstall`
removes it first; this also deletes that app's data on the target.

These steps were followed from a clean clone on macOS with DevEco Studio 6.1.1.280 and
the Pura 9 emulator (task T-304, `orchestration/reports/T-304.md`).

## Demo setup: the model key

The package contains no API key. Saving photos and notes and loading the demo history
work without one. Before the digest can understand what was saved, one step is needed on
the device:

1. Open "Morning digest" and hold its title for about two seconds (the gesture needs 1.5
   seconds). The "Demo setup" screen opens. It is hidden on purpose: the normal screens
   have no key field, because the model stands in for one inside the OS.
2. Paste an OpenAI API key and save it. The screen then shows only the last four
   characters. The key is stored on the device only, is left out of the app's backup, and
   is sent to OpenAI to authenticate the requests and nowhere else.

Without a key the night run and Retry do not start; the page says that the demo is not
set up and names this screen. The screen removes spaces from a pasted key and refuses one
with characters no key has, because a phone keyboard can change a key while it is pasted.
A key saved by a build from before this screen is not used: it was a key for another
provider.

## What runs on the emulator and what needs a device

| Part | Emulator | Phone | Source |
| --- | --- | --- | --- |
| Build, install, launch | yes | yes | checkpoint CP-01 (phone), report T-001 (emulator) |
| On-device text recognition (Core Vision Kit) | no: `canIUse` is false | yes | probe app |
| Natural Language Kit | no: `canIUse` is false | yes, but not used (see platform feedback) | probe app |
| Calendar event with reminder (Calendar Kit) | not yet tried | yes | probe app |
| Notifications | not yet tried | yes, after the user allows them | probe app |
| Extraction by the cloud model | not yet tried; needs internet access | not yet tried in this app | - |

So the photo and screenshot path needs the phone. On the emulator the app must show a
clear message instead of recognising text. Whether recognition falls back to the cloud
model on the emulator is an open decision in the spec.

The probe app was a separate throwaway project and is not in this repository. Its
findings are in [`orchestration/PLATFORM_FACTS.md`](orchestration/PLATFORM_FACTS.md).

## What is simulated

| Part | Status |
| --- | --- |
| Text recognition from photos and screenshots | real, on the device (Core Vision Kit) |
| Understanding the text | real, by an OpenAI model called with an API key; it stands in for a model that would live in the OS, and the app says so on screen. Only text is sent, never the image |
| Calendar event with reminder | real (Calendar Kit) |
| Rarity logic | real, simple rules over the stored history |
| The person's history | **simulated:** a mock user with artificial history |
| Call and message history | **simulated:** ordinary apps cannot read it |
| Overnight trigger | **simulated:** a button in the demo |

Everything simulated is labelled as such in the UI, in this README and in the recording.

## Architecture

A native ArkTS/ArkUI app with one module, `entry`. Paths are under `entry/src/main/ets/`.

| Layer | Files | Role |
| --- | --- | --- |
| Model | `model/Capture.ets` | `Capture` (one saved thing), `Suggestion` (what was understood), and strict parsing of local date-times |
| Storage | `data/CaptureStore.ets`, `data/Settings.ets` | the inbox as one JSON file in the app sandbox, written to a temporary file and renamed so a failed save keeps the previous inbox; the API key in device preferences |
| Understanding | `services/OcrService.ets`, `model/Extractor.ets`, `services/understanding/`, `services/ClaudeExtractor.ets` | text recognition on the device; one request per saved text to the cloud model, sent once more after a failure that may pass, with the answer validated before it is used. The digest depends on the `Extractor` interface, which names no provider. The digest page uses `understanding/OpenAiExtractor.ets` for the OpenAI model. `ClaudeExtractor.ets`, written first for the Anthropic API, is still in the code and unused |
| Actions | `services/DigestService.ets`, `services/CalendarService.ets` | the night step over everything still waiting; the calendar event for an accepted suggestion |
| UI | `pages/` | scaffold page today; the screens are tasks T-001 and T-002 |

Data flow:

```text
photo or screenshot --OcrService--> text --+
                                           +--> Capture (new) --> CaptureStore
typed note --------------------------------+

night step (DigestService), one capture at a time:
  Capture (new | failed) --Extractor--> Suggestion --> Capture (digested)
                                    \-> error ------> Capture (failed, can be retried)

morning:
  accept  --CalendarService--> system calendar event with reminder --> Capture (added)
  dismiss ------------------------------------------------------------> Capture (dismissed)
```

Design points:

- **What leaves the device.** The text of every capture the user saved is sent to the cloud model: the
  text recognised in a photo or screenshot, and the text of a typed note. Each request
  also carries the day the text was saved and the current day. Photos and screenshots
  themselves are never uploaded. The text goes to OpenAI, a third party; the digest page
  and the "Demo setup" screen say so. The simulated calls and messages and the mock
  history are not sent: they are built in already understood. The API key is sent to
  OpenAI with each request and nowhere else. It is stored in device preferences, and the app's backup is
  limited to its files directories, so the key is not part of a system backup.
- **Wrong model output.** The answer must match a JSON schema. Dates are then checked as
  real local date-times, and a suggestion counts as actionable only if its start lies in
  the future. Text inside a capture is treated as data, not as instructions.
- **Failures.** One failed item does not stop the night step; it stays in the inbox with
  its error and is tried again in the next run. A service either returns a valid value or
  throws an error whose message can be shown to the user.
- **Permissions.** `INTERNET`, `READ_CALENDAR` and `WRITE_CALENDAR`. Calendar access is
  requested when an event is added. Photos come through the system photo picker,
  which needs no permission.

The interfaces between the parts are in [`orchestration/CONTRACTS.md`](orchestration/CONTRACTS.md),
cross-cutting decisions in [`docs/DECISIONS.md`](docs/DECISIONS.md).

## AI

AI is used in two ways, both documented in [`AI_WORKFLOW.md`](AI_WORKFLOW.md):

- **In the product:** an OpenAI model (`gpt-6-luna`) turns saved text, recognised or
  typed, into a suggestion. It is called with an API key that is entered once on the
  phone; see [Demo setup](#demo-setup-the-model-key). Only text is sent, with the day it
  was saved and the current day; it goes to OpenAI, a third party, and on the phone images
  stay on the phone. **On the emulator**, which cannot read text on the device, each new
  gallery image is also sent to the same model to read its text, in place of Core Vision Kit
  (T-111); the emulator's screens say so, and the capture is labelled as simulated
  recognition. The app presents the model as a system model that is simulated through the
  cloud, and says so on the digest page. A failed request never becomes a suggestion: the
  item stays in the inbox with its error and can be retried.
  The model has answered the app in one session so far, on the phone with a real key:
  two saved items were understood and an accepted suggestion became a calendar event
  (report T-005). The test fixtures have not been sent to the model yet; that is task
  T-104.
- **In development:** four people each run a coding agent on one task at a time. The
  working agreement, the tasks, the reports and the checkpoints are in
  [`orchestration/`](orchestration/README.md).

## Platform feedback

Collected from [`orchestration/PLATFORM_FACTS.md`](orchestration/PLATFORM_FACTS.md),
[`AI_WORKFLOW.md`](AI_WORKFLOW.md) and the task reports in `orchestration/reports/`: every
report of a task merged up to pull request #30. Checked on a HUAWEI Pura 70 with
HarmonyOS 6.0.0 (API 20) unless marked otherwise; rows that name a report come from the
development machines, the emulator or, for report T-200, the phone.

### Problems

| Area | What we hit | What we did |
| --- | --- | --- |
| Emulator | Core Vision Kit and Natural Language Kit are not available on the emulator (`canIUse` is false). The central feature cannot be shown there. | Verify on the phone; show a clear message on the emulator. |
| Natural Language Kit | Entity extraction missed the date and the place in English text. | Understanding is done by a cloud model. |
| Reminders | Agent reminders (`reminderAgentManager`) fail for an ordinary app on the phone. | Reminders are calendar events (Calendar Kit). |
| Text recognition | The recogniser lists zh-CN, en, ja, ko and zh-TW. German is not in the list. | It still read a photographed German poster, so we use it as it is. |
| Gallery access | *From the documentation:* reading the gallery needs `ohos.permission.READ_IMAGEVIDEO`, a restricted permission granted only after a review of about three working days and only for a few use cases. | The user picks each photo through the system picker. Automatic processing of new screenshots is out of scope. |
| Calls and messages | *From the documentation:* call logs and messages are behind restricted permissions. | That source is simulated and labelled. |
| Other apps' notifications | *From the documentation:* subscribing to them exists only from API 22; the test phone is API 20. | Dropped. |
| Ringer and do-not-disturb | *From the documentation:* apps cannot set the ringer mode, and the do-not-disturb query exists only from API 23. | Dropped. |
| Speech | *From the documentation:* the system speech recogniser supports Chinese only. | No voice input. |
| API levels | An API introduced after API 20 compiles against a newer SDK but fails on an API 20 phone. | Check the API level of every call before using it. |
| Multi-device | The watch was available only at the organisers' desk, Wear Engine approval takes one to two weeks, and distributed APIs need a shared account. | Cross-device ideas were dropped. |
| Signing | Signing is per developer and tied to the bundle name, and `devecocli signature generate` does not work outside mainland China. | Each developer generates signing material in DevEco Studio; the block is kept out of git. |
| Installing | *Report T-001:* the emulator refused a build with `9568332 install sign info inconsistent` after an earlier build with a different signature. | `devecocli run --uninstall`, which also deletes the app's data. |
| Installing | *Report T-200:* a check that needs the first-time permission dialog needs a fresh install, and `devecocli run --uninstall` was the only way found to get one. It wipes the app's data on the phone. | Used it with the tester's agreement; the captures saved on the phone before were lost. |
| Tooling | *Report T-001:* `hdc` is not on the `PATH`; it sits inside the DevEco Studio SDK folder. | Call it by its full path. |
| DevEco CLI | Several commands are region-restricted (`auth login`, `signature generate`, `check compat`, the emulator sensor and power controls). | Use DevEco Studio for those. |
| ArkTS | Untyped object literals are not allowed, which makes building a JSON request body verbose. | The JSON schema of the model's answer is kept as text. |
| ArkTS | *Report T-307:* there is no structural typing. A class that matches an interface still needs an explicit `implements` before it can be passed where the interface is expected. | Add `implements` to the class. |
| ArkTS | *Report T-201:* the warning "Function may throw exceptions. Special handling is required." is attached to the function that contains the call, even when every caller wraps that function in `try`. | Move the call inside a `try` block in the function itself. |
| Build | *Reports T-201, T-202, T-106:* the build does not compile an `.ets` file that nothing imports. A new file can contain compile errors and `devecocli build` still passes. | Compile a new file through a temporary import that is not committed, until something uses it. |
| Unit tests | *Report T-300:* `hvigorw test` prints `BUILD SUCCESSFUL` and exits with 0 when a unit test fails. The failure shows only as `ERROR:` lines in the output and in a result file. | `scripts/unit-test.mjs` reads the result file and sets the exit code. |
| Unit tests | *Report T-300:* `devecocli` 1.3.12 has no command for local unit tests; `devecocli testing` needs the separate DevEco Testing product. | The tests run through `hvigorw`, wrapped by the script. |
| Unit tests | *Report T-300:* `console.info` output from a local unit test does not appear in the hvigor output. | Show a value through the message of a temporary assertion. |
| Unit tests | *Reports T-100, T-304:* on a checkout without `oh_modules` the local tests cannot resolve `@ohos/hypium` (`Failed to resolve OhmUrl`). | Run `devecocli build` or `ohpm install --all` once first; see [Test](#test). |
| Toolchain | *Report T-301:* nothing can be built or run without DevEco Studio, so a teammate without it cannot verify the build steps they write. | Tasks are assigned by what each person can run, and a teammate with DevEco Studio followed the steps (*report T-304*). |
| DevEco CLI | *Reports T-100, T-101, T-302, T-307:* `devecocli` is installed separately from DevEco Studio. On one machine it was not installed yet while four tasks were written, so `devecocli build` could not be run there. | Where possible the author built with `hvigorw assembleHap` from DevEco Studio; the reviewer ran `devecocli build`. |
| DevEco CLI | *Report T-304:* version 1.3.12 advertises `1.3.13-alpha` after its commands, although updating would overwrite the organisers' patches. | Ignore the hint; see [Build](#build). |
| DevEco CLI | *Report T-004:* when the emulator had locked its screen, `devecocli ui click` failed with "Node not found" instead of reporting a locked screen. | Swipe up and start the ability again with `aa start`. |
| DevEco CLI | *Report T-004:* `devecocli ui scrollsearch` does not accept a comma inside a `text=` value ("Selector parse error"). | Match a prefix with `text^=`. |
| DevEco CLI | *Report T-005:* `devecocli ui longclick` presses for 1000 ms by default, which is shorter than the app's 1500 ms long press, so the first try did nothing. | Pass `--duration 2000`. |
| Text input | *Report T-005, notes:* when the API key was pasted into a text field on the phone, the keyboard added spaces and changed letters, and the service rejected the key. | The setup screen removes spaces and refuses a key with characters no key has. |
| Emulator | *Report T-304:* starting the emulator outside DevEco Studio stops at an interactive license prompt, so an agent cannot start it unattended. | Start it from DevEco Studio's Device Manager. |

### What worked well

- Core Vision Kit text recognition works on the phone, on the device itself, and it read a photographed German poster although German is not among its listed languages.
- A Calendar Kit event with a reminder is created from an ordinary app.
- Notifications are published once the user allows them.
- The system photo picker needs no permission, which keeps the permission list short.
- `devecocli` lets a coding agent build, install, launch, read logs and inspect the UI
  from the command line; an agent drove the emulator through `devecocli ui` to check the
  note path (*report T-001*).
- `devecocli docs search` made it possible to check ideas against the HarmonyOS
  documentation before writing code.
- Local unit tests run on the development machine in about five seconds, without a device,
  and the test runtime follows the `TZ` environment variable, which made the
  daylight-saving cases testable (*report T-300*).
- Renaming a file inside the app sandbox worked on the emulator on the first try
  (*report T-204*). Saving over an existing inbox file worked there too (*report T-202*)
  and on the phone (*report T-200*).

## Repository map

| Path | Content |
| --- | --- |
| `entry/` | the app module |
| `orchestration/` | spec, contracts, verified platform facts, tasks, reports, checkpoints |
| `docs/` | decisions log |
| `AI_WORKFLOW.md` | how AI tools were used, and the AI feature of the product |
| `HACKATHON_BRIEF.md` | the brief |
| `AGENTS.md` | rules for people and agents working in this repository |
| `hackathon-resources/` | the organisers' guides, unchanged |
