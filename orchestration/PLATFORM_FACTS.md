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

## Constraints that follow

- The phone is API 20: an API introduced later compiles against a newer SDK but fails on the device.
- Device-only behaviour needs a fallback or a clear message on the emulator.
- Signing is per developer. Do not commit `signingConfigs` from `build-profile.json5`.
