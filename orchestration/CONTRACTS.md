# Contracts

The interfaces below are what tracks rely on. The ArkTS source is the single source of
truth; this page says who owns each one and who consumes it.

Changing a signature, a field or a status value is a `conductor` task of its own. Adding a
new file inside your own track is not a contract change.

## Data

| Type | File | Owner | Consumers |
| --- | --- | --- | --- |
| `Capture`, `CaptureStatus`, `CaptureSource` | `entry/src/main/ets/model/Capture.ets` | conductor | all |
| `Suggestion`, `SuggestionKind` | `entry/src/main/ets/model/Capture.ets` | conductor | all |
| `CAPTURE_SOURCES`, `CAPTURE_STATUSES`, `SUGGESTION_KINDS` | `entry/src/main/ets/model/Capture.ets` | conductor | anyone validating stored or model data |
| `localDateTimeToMillis`, `isLocalDateTime` | `entry/src/main/ets/model/Capture.ets` | conductor | understanding, actions |
| `Extractor` | `entry/src/main/ets/model/Extractor.ets` | conductor | understanding (implements it), actions (`DigestService`), ui (picks the implementation) |

`Capture.status` moves only along: `new` → `digested` | `failed` → `added` | `dismissed`.
A `failed` capture may be retried and become `digested`.

`Capture.source` is one of `photo`, `screenshot`, `note`, `call`, `message`. `call` and
`message` come only from the simulated source.

`Capture.demo` is `true` for artificial data: the mock user's history and the simulated calls
and messages. Absent means real. Removing demo data must never touch a capture without it.

`Suggestion.kind` is one of `event`, `product` (a label or advertised product),
`social_post`, `note` (a note to act on), `call` (a call to return), `message` (a message to
reply to), `other`. Text with no clear kind is `other` and not actionable.

`Suggestion.rarity` is a number from 0 (usual) to 1 (rare) against the user's history, and
`Suggestion.rarityReason` is one line saying why it stands out. Both are absent until the
item has been scored.

Dates in a `Suggestion` are local date-times written `YYYY-MM-DDTHH:MM`, or empty when unknown.

## Tasks and plans (CP-03)

| Type | File | Owner | Consumers |
| --- | --- | --- | --- |
| `Item`, `ItemType`, `ItemStatus`, `PlanGroup`, `itemRank` | `entry/src/main/ets/model/Item.ets` | conductor | all |
| `UserProfile`, `NightInput`, `NightCapture`, `KnownItem`, `NightResult`, `RankedItem`, `RankUpdate` | same file | conductor | understanding, actions |
| `NightRanker` | same file | conductor | understanding (implements it), actions (`NightService`), ui (picks the implementation) |
| `MORNING_LIMIT`, `IMPORTANCE_THRESHOLD`, `PLAN_LIMIT`, `REMIND_LATER_STEP`, `IGNORED_STEP` | same file | conductor | actions |

An item's rank is `itemRank(item)`: `importance` (from the model, replaced by a later run)
plus `adjust` (from the user's answers, changed only by the app), kept between 0 and 1.

`Item.status` moves only from `open` to `done`. `Item.group` is one of `PLAN_GROUPS`; a
task has `other`. `shown` and `snoozed` are cleared by every night run.

A capture is still the inbox entry. In this flow it moves `new` → `digested` | `failed`;
`added` and `dismissed` belong to the digest flow and are not set any more.

Planned services, each promised by its task until it is merged: `OpenAiNightRanker`
(understanding, T-108), `ItemStore` and `Ranking` (actions, T-206), `NightService`,
`DEMO_PROFILE` and `withDemoItems` (actions, T-207).

## Services

| Service | File | Owner | Consumers | Promise to consumers |
| --- | --- | --- | --- | --- |
| `OcrService` | `services/OcrService.ets` | understanding | ui | `recognizeFromUri(uri)` returns the text or throws; `isSupported()` is false on the emulator |
| `Extractor` implementations | `services/ClaudeExtractor.ets`, `services/understanding/` | understanding | actions | `extract(text, apiKey, savedAt, now)` returns a validated `Suggestion` or throws `ExtractionError` with a message fit to show. Only `text` and the two dates are sent to the model |
| `ClaudeExtractor` | `services/ClaudeExtractor.ets` | understanding | ui | implements `Extractor` with the Anthropic API; stays unused once the OpenAI extractor lands, until the team removes it |
| OpenAI extractor (T-106) | `services/understanding/` | understanding | ui | implements `Extractor` with the OpenAI API and the key from `getOpenAiApiKey()`; it becomes the one the digest uses |
| `DigestService` | `services/DigestService.ets` | actions | ui | built with any `Extractor`; `run(captures, apiKey, now, onItemDone)` passes `apiKey` to it, updates captures in place and calls back after each item; never throws for a single bad item |
| `CalendarService` | `services/CalendarService.ets` | actions | ui | `addEvent(context, suggestion)` returns the event id or throws with a message fit to show |
| `CaptureStore` | `data/CaptureStore.ets` | actions | ui | `load()` never throws and accepts every source and status in the model; a file it cannot read is set aside, never overwritten (T-204); `save()` keeps the previous inbox if it fails |
| `DigestNotifier` | `services/actions/DigestNotifier.ets` | actions | ui | `notify(context, report)` never throws; it returns a status (`published`, `nothing`, `notAllowed`, `failed`) and a message fit to show |
| `Settings` | `data/Settings.ets` | actions | ui | `getOpenAiApiKey()` / `setOpenAiApiKey(value)` keep the OpenAI key in device preferences only, outside backup; `getApiKey()` / `setApiKey(value)` are the Anthropic key, kept until the Anthropic extractor is removed. The two never mix |
| `DemoHistory` | `data/DemoHistory.ets` | actions | ui | `withDemoHistory(captures, now)` adds the mock user's history (past, digested, `demo: true`) without doubling it; `withoutDemoData(captures)` removes exactly the captures with `demo: true`; `demoCount`, `isDemo` |
| `Rarity` | `services/actions/Rarity.ets` (with `FollowUp.ets`) | actions | ui | `applyRarity(captures)` scores digested findings against the earlier history and returns how many changed; `unusualFirst(captures)` orders them for the digest; `standsOut(score)` is true from 0.5. Calls and messages are scored by past follow-ups, everything else by how uncommon its kind is |
| Simulated source | `services/actions/SimulatedContacts.ets` | actions | ui | `withSimulatedCaptures(captures, now)` adds today's simulated missed calls and unanswered messages, already digested and `demo: true`, without doubling them or re-offering one the user decided on. Reads nothing from the device |

All paths are under `entry/src/main/ets/`.

## Errors

A service either returns a valid value or throws an `Error` whose `message` can be shown to
the user as it is. The UI track shows it; it does not reinterpret it.
