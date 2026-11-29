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

## Verified on the emulator as a system app (2026-11-29)

The DevEco emulator "Pura 90" (HarmonyOS 6.1.1, API 24) accepts a HAP post-signed with the
Full SDK development identity as a system app. The retail Pura 70 does not. All of the
below was checked on the emulator with a probe built from KitProbe and system-signed; see
`docs/build-system-app.md`.

| Fact | How |
| --- | --- |
| A HAP signed with the SDK dev identity installs as `isSystemApp: true` (`bm dump`) | sign helper + `hdc install` |
| Restricted permissions `READ_CALL_LOG`, `READ_IMAGEVIDEO`, `READ_MESSAGES` are accepted at install | `bm dump` |
| `READ_IMAGEVIDEO` is granted through the normal user dialog; `photoAccessHelper.getAssets` then lists the photos | probe, system_basic |
| `photoAccessHelper.registerChange('file://media/Photo', true, cb)` fires on a new photo: the callback gets `NotifyType.NOTIFY_ADD` and the new asset URI | probe; a system screenshot added the photo, the callback logged it |
| A system screenshot (key combo `uinput -K -d 17 -d 18 -i 400 -u 18 -u 17`) lands in the system gallery | probe |
| The call log is readable: query of `datashare:///com.ohos.calllogability/calls/calllog` succeeds, but needs the app to self-grant `READ_CALL_LOG` (the user dialog refuses it), which needs `GRANT_SENSITIVE_PERMISSIONS` at `system_core` | probe; the log is empty (no SIM, no way found to place a call) |
| The app can **write** the call log: after a self-grant of `WRITE_CALL_LOG` (same way as `READ_CALL_LOG`), `helper.insert(calllog, {phone_number, display_name, call_direction, answer_state, begin_time, end_time, ring_duration, talk_duration})` returns the new id, and a query returns the rows | probe, 2026-11-29; three rows inserted and read back |
| Inserted rows appear in the system Phone app (`com.ohos.contacts`) like real calls. `answer_state` 0 is shown as **missed** (red), 2 as **rejected** (red, hung-up icon), 1 as **answered**; `call_direction` 0 is incoming | probe + screenshot of the Phone app |
| The Phone app shows the date of those rows as 1970/1/1 whether `begin_time` and `start_time` are in seconds or milliseconds; the field it reads for the date is not found yet. The values come back exactly as written, so our own reading is not affected | probe + screenshot |
| The call log table has 60 columns, among them `id`, `phone_number`, `display_name`, `call_direction`, `answer_state`, `begin_time`, `end_time`, `ring_duration`, `talk_duration`, `is_read`, `is_block`, `start_time`, `create_time` | probe, `columnNames` of the query |
| `mediatool send` (register a file into the gallery from the shell) is refused on permissions | shell |
| The gallery change-notification API (`registerChange`, `NotifyType`, `DefaultChangeUri`) is in the public SDK with types; the call-log DataShare and permission self-grant are not, and are called untyped | SDK read |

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
