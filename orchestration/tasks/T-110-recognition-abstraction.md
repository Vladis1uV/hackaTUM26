# T-110 Recognition: real on the phone, simulated on the emulator

- Track: understanding
- Owner: @Arsen1y24
- Status: to do
- Depends on: none. Can be built and unit-tested without the emulator.

## Goal
One interface turns an image into text, with two implementations chosen at runtime: the real
Core Vision Kit on the phone, and a local stub on the emulator (which has no OCR). The image
never leaves the device in either case.

## Paths
`entry/src/main/ets/model/Recognizer.ets` (the interface), `entry/src/main/ets/services/`
(the two implementations and the chooser), tests under `entry/src/test/understanding/`.

## Acceptance
- [ ] `Recognizer` interface: `recognize(uri: string): Promise<string>` returns the text or throws an `Error` whose message can be shown. A second return field or a companion flag says whether the result is simulated.
- [ ] `VisionKitRecognizer` wraps the existing `OcrService` (real Core Vision Kit); `simulated` is false.
- [ ] `SimulatedRecognizer` maps a known demo image to known text, keyed by the file name or a tag in the uri; `simulated` is true. For an image it does not know, it returns a short honest placeholder ("A photo the demo does not have text for") rather than throwing. It reads no network and no model.
- [ ] `chooseRecognizer()` returns the Vision Kit one when `canIUse('SystemCapability.AI.OCR.TextRecognition')` is true, otherwise the simulated one. A unit test covers both branches with the capability stubbed.
- [ ] The demo image texts live in one place so T-109 and the demo script can match them; at least the poster and screenshot used in the demo are covered.
- [ ] `node scripts/unit-test.mjs` and `devecocli build` pass; compile the new files through a temporary import and say so in the report.
- [ ] Checked on: build and unit tests. Real OCR on the phone is already verified (PLATFORM_FACTS); the simulated path is checked on the emulator in T-210.

## Out of scope
Watching the gallery (T-210), the screens (T-006), sending anything to the model.

## Pointers
`services/OcrService.ets`; `orchestration/PLATFORM_FACTS.md` ("Core Vision Kit ... not
available" on the emulator); the demo images named in `docs/demo-script.md`.
