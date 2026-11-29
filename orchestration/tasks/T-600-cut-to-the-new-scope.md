# T-600 Cut everything the new scope removes

- Track: conductor
- Owner: @Vladis1uV
- Status: blocked by T-111
- Depends on: T-111 (#50), so its recognizer is not cut by mistake.

## Goal
The app holds only what CP-05 keeps: gallery images become captures with their text, and the
Demo setup keeps the key. Notes, plans, the morning lists, the digest flow, rarity, the
simulated calls, the Anthropic extractor and the phone build are gone, with their tests and
strings. The app builds and runs on the emulator; it shows the list of captures until T-606.

## Paths
All of `entry/src/main/ets/`, `entry/src/main/resources/`, `entry/src/test/`, `scripts/`
(only the night scripts), `orchestration/CONTRACTS.md`.

## What stays
- `model/Capture.ets` (reduced: sources `photo` and `screenshot`; statuses `new` → `read` |
  `failed`; no `suggestion`), `model/Recognizer.ets`.
- `data/CaptureStore.ets`, `CaptureValidation.ets`, `SandboxFile.ets`, `ImageKeeper.ets`,
  `InboxRecovery.ets`, `Settings.ets` (the OpenAI key only).
- `services/understanding/`: `OpenAiProtocol.ets`, `ExtractionError.ets`, `OneRetry.ets`,
  `RecognizerChoice.ets`, `SimulatedRecognizer.ets`, `DemoImageTexts.ets`, the cloud recognizer of T-111.
- `services/actions/GalleryWatcher.ets`, `GalleryIngest.ets`; `services/CalendarService.ets`
  (T-604 adapts it).
- `pages/Index.ets` (reduced to a list of captures and the way into Demo setup), `pages/DemoSetupPage.ets`.
- `scripts/system-run*.mjs`, `scripts/unit-test*.mjs`; `entry/hvigorfile.ts`.

## What goes
Everything else that only served the removed features, among them: `model/Item.ets`,
`model/Extractor.ets`; `ClaudeExtractor`, `OpenAiExtractor`, `ExtractionPrompt`, `AnswerParser`,
`NightProtocol`, `OpenAiNightRanker`, `DigestService`, `OcrService`, `VisionKitRecognizer`;
`DigestNotice`, `DigestNotifier`, `FollowUp`, `NightService`, `Ranking`, `Rarity`,
`SimulatedContacts`; `DemoHistory`, `DemoItems`, `DemoProfile`, `ItemStore`, `ItemValidation`;
`DigestPage`, `MorningPage`, `PlansPage`, `PlanGroupPage`; the note input; the photo picker;
the components and strings only these used; `scripts/night-*.mjs`; the Anthropic key in
`Settings` and Demo setup. The notification permission or slot if nothing else uses it.

## Acceptance
- [ ] Nothing in "What goes" is left, and nothing imports it. `grep -ri "note\|plan\|digest\|rarity\|anthropic\|claude" entry/src` finds only words in unrelated meanings; say which in the report.
- [ ] Stored data from older builds does not crash the app: a capture with a removed source or status is dropped on load (and counted in the log), not shown.
- [ ] `CONTRACTS.md`: the removed types and services are gone from the tables; the CP-05 section is unchanged.
- [ ] `node scripts/unit-test.mjs` and `devecocli build` pass.
- [ ] Checked on: emulator, system build (`scripts/system-run.mjs`): a system screenshot becomes a capture with its text, and the screen shows it.

## Out of scope
New features. Renaming the app. The widget.

## Pointers
`orchestration/checkpoints/CP-05.md`; `orchestration/SPEC.md`; `docs/build-system-app.md`.
