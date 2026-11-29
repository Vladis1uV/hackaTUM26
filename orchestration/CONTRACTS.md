# Contracts

The interfaces below are what tracks rely on. The ArkTS source is the single source of
truth; this page says who owns each one and who consumes it.

Changing a signature, a field or a status value is a `conductor` task of its own. Adding a
new file inside your own track is not a contract change.

## CP-05: suggestions about what is unusual

All of CP-05 is merged (T-600 to T-604). The types below are in the code as listed.

| Type | File | Created by | Shape |
| --- | --- | --- | --- |
| `CallRecord` | `model/Calls.ets` | T-601 | `id` (call log id, as text), `number`, `name`, `time` (ms), `state`: `missed` \| `rejected` \| `answered`, `direction`: `in` \| `out`, `talkSeconds`, `demo` |
| `CallerStats` | `model/Calls.ets` | T-601 | per number over the last 30 days: `number`, `name`, `calls`, `answered`, `missed`, `rejected`, `lastCall` (ms) |
| `HistoryText` | `model/History.ets` | T-602 | `day` (`YYYY-MM-DD`), `source`: `photo` \| `screenshot`, `text`, `demo` |
| `NightRequest` | `model/Night.ets` | T-603 | `now`; `day`: the day's captures (`id`, `source`, `savedAt`, `text`) and `CallRecord`s; `history`: `HistoryText[]` and `CallerStats[]` |
| `Suggestion` | `model/Night.ets` | T-603 | `id`, `sourceId` (capture or call id), `source`, `title`, `why`, `unusual` (0..1), `start`, `end` (local `YYYY-MM-DDTHH:MM` or ''), `place`, `searchQuery`, `callNumber`, `callName`, `runDay`, `status`: `open` \| `dismissed` \| `done`, `demo` |
| `UNUSUAL_THRESHOLD`, `WIDGET_LIMIT`, `HISTORY_DAYS` | `model/Night.ets` | T-603 | 0.5, 3, 30. the widget no longer uses `WIDGET_LIMIT` (`widgetSuggestions`): it scrolls through all (PR #63) |

Rules:
- A suggestion is shown only when `unusual >= UNUSUAL_THRESHOLD` and `status` is `open`; the
  widget shows all of them by `unusual` and scrolls. The app has no list of suggestions yet.
- The buttons come from the fields: `start` → Add to calendar; `searchQuery` → Look it up;
  `source` `call` → Call back. Every suggestion has Dismiss. Add to calendar and Call back set
  `done`; Dismiss sets `dismissed`; Look it up leaves the suggestion open. A status never goes
  back to `open`; "Start the night over" in Demo setup deletes all suggestions instead.
- A search link is built by the app from `searchQuery`; the model never supplies a URL.
- A later night run never re-suggests a `sourceId` that already has a suggestion.

Services: `CallLog` (`services/actions/CallLog.ets`, made with a UIAbility context:
`recent(days, now)`, `stats(records)`, `seedDemo(now)`, `addMissedCall(now)`, `removeDemo()`);
`HistoryStore` (`data/`); `SuggestionStore` (`data/`); `OpenAiNightJudge`
(`services/understanding/`); `NightRun` (`services/actions/`); the widget
(`formability/SuggestionFormAbility.ets`, `widget/`; `updateWidgets(context)` redraws every
placed widget).

## Data

| Type | File | Owner | Consumers |
| --- | --- | --- | --- |
| `Capture`, `CaptureStatus`, `CaptureSource` | `entry/src/main/ets/model/Capture.ets` | conductor | all |
| `CAPTURE_SOURCES`, `CAPTURE_STATUSES` | `entry/src/main/ets/model/Capture.ets` | conductor | anyone validating stored data |
| `localDateTimeToMillis`, `isLocalDateTime` | `entry/src/main/ets/model/Capture.ets` | conductor | understanding, actions |
| `Recognizer`, `RecognitionSource`, `RECOGNITION_SOURCES` | `entry/src/main/ets/model/Recognizer.ets` | conductor | understanding (implements it), actions (`GalleryIngest`), ui (labels) |

`Capture.source` is `photo` or `screenshot`: a new image in the gallery.

`Capture.status` moves only along `new` → `read` | `failed`. `new` while its text is read,
`read` with the text, `failed` with `error`.

`Capture.recognitionSource` says where the text came from: `cloud` (the OpenAI model, on the
emulator), `simulated` (the offline stub without a key) or `device` (kept for the type; no
build reads on the device since CP-05). An older capture with `recognitionSimulated: true`
reads as `simulated`. A stored capture with a removed source or status (a note, a call, a
digested item) is dropped on load and counted in the log (T-600).

Dates are local date-times written `YYYY-MM-DDTHH:MM`, or empty when unknown.

## Services

| Service | File | Owner | Consumers | Promise to consumers |
| --- | --- | --- | --- | --- |
| `CaptureStore` | `data/CaptureStore.ets` | actions | ui | `load()` never throws; a file it cannot read is set aside, never overwritten (T-204); `save()` keeps the previous inbox if it fails |
| `Settings` | `data/Settings.ets` | actions | ui | `getOpenAiApiKey()` / `setOpenAiApiKey(value)` keep the OpenAI key in device preferences only, outside backup |
| `GalleryWatcher`, `GalleryIngest` | `services/actions/` | actions | ui | the watcher asks for `READ_IMAGEVIDEO` and turns each new gallery image into a capture through the page's sink; a recognizer is chosen for every image; never throws to its caller |
| `chooseRecognizer(apiKey)` | `services/understanding/OpenAiVisionRecognizer.ets` | understanding | ui | the OpenAI model reads the image when a key is saved (T-111); the offline simulation otherwise, so nothing is sent |
| `CalendarService` | `services/CalendarService.ets` | actions | ui | `addEvent(context, entry)` takes a `CalendarEntry` (title, start, end, location, summary) and returns the event id or throws with a message fit to show; the widget's Add to calendar uses it |

All paths are under `entry/src/main/ets/`.

## Errors

A service either returns a valid value or throws an `Error` whose `message` can be shown to
the user as it is. The UI track shows it; it does not reinterpret it.
