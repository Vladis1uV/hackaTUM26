# Platform facts

Checked on the team's device (HUAWEI Pura 70, HarmonyOS 6.0.0, API 20) or in the HarmonyOS
documentation. Add a line when you verify something; say how you verified it.

## Verified on the device

| Fact | How |
| --- | --- |
| Core Vision Kit text recognition works on the phone | probe app, 2026-11-28 |
| It reports the languages zh-CN, en, ja, ko, zh-TW, and still read a photographed German poster | probe app |
| Natural Language Kit entity extraction misses dates and places in English text | probe app |
| Agent reminders (`reminderAgentManager`) fail for an ordinary app | probe app |
| A Calendar Kit event with a reminder is created | probe app |
| Notifications are published after the user allows them | probe app |
| The signed debug build of this app installs and launches | `devecocli run`, 2026-11-28 |
| `fileIo.renameSync` replaces an existing file (the inbox save in `CaptureStore`) | report T-200, 2026-11-28 |
| A notification published with a fixed id replaces the previous one instead of stacking | report T-200 |
| Tapping a notification starts the app from a stopped state | report T-200 |
| `requestEnableNotification` shows no dialog once notifications were switched off in Settings | report T-200 |
| Publishing into a switched-off notification slot (`SERVICE_INFORMATION`) is refused | report T-200 |
| An HTTPS request to the OpenAI Responses API succeeds from the app with `ohos.permission.INTERNET` | report T-005, 2026-11-29 |
| Text pasted into a password field can arrive changed: the keyboard added spaces and replaced letters in a pasted API key | report T-005, 2026-11-29 |
| An accepted suggestion with a date becomes an event in the system calendar | report T-005, by hand, 2026-11-29 |

## Verified on the emulator

| Fact | How |
| --- | --- |
| Core Vision Kit and Natural Language Kit are not available (`canIUse` is false) | probe app |

## From the documentation, not yet tried

| Fact |
| --- |
| Reading the user's gallery needs `ohos.permission.READ_IMAGEVIDEO`, a restricted permission; the photo picker needs none |
| That permission is granted only after AppGallery Connect review (about three working days) and only for backup, album organising or automatic video generation |
| Call logs and messages are behind restricted permissions |
| Subscribing to other apps' notifications exists only from API 22 |
| Apps cannot set the ringer mode; the do-not-disturb query API exists only from API 23 |
| Deferred background work can be conditioned on charging and idle (`workScheduler`) |
| The system speech recogniser supports Chinese only |

## Tooling

| Fact | How |
| --- | --- |
| `devecocli ui longclick` presses for 1000 ms unless `--duration` is given | report T-005 |
| `devecocli run --uninstall` is the only found way to get a first-install state; it wipes the app's data | report T-200 |
| hvigor compiles only files reachable from an entry point; a file nothing imports is not checked | reports T-106 and T-001 |

## Constraints that follow

- The phone is API 20: an API introduced later compiles against a newer SDK but fails on the device.
- Device-only behaviour needs a fallback or a clear message on the emulator.
- Signing is per developer. Do not commit `signingConfigs` from `build-profile.json5`.
