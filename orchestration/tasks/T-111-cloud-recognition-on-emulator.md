# T-111 Cloud text recognition on the emulator

- Track: understanding
- Owner: @Vladis1uV
- Status: in review
- Depends on: T-110, T-210 (merged)

## Goal
On the emulator, which has no on-device text recognition, a new gallery image is read by the
OpenAI model, so a real screenshot (a concert, a post) becomes a real capture and the night
run can turn it into a task or a plan. The phone keeps Core Vision Kit, and there the image
never leaves the device.

## Paths
`entry/src/main/ets/services/` (a vision recognizer and the choice), its protocol under
`services/understanding/`, the Today page wiring, the disclosure strings and where they are
shown, tests under `entry/src/test/understanding/`, and the decision, spec and README lines
that said the image never leaves the device.

## Acceptance
- [ ] Where `canIUse(OCR)` is false, a key is set and the gallery is watched, the image is scaled (longer side at most 1280 px), sent as a JPEG to the OpenAI Responses API with a transcription prompt (`store: false`), and the answer becomes the capture's text. An image without text gives no capture.
- [ ] Without a key the offline stub from T-110 is used, so nothing is sent. The key is read for every image, so one entered later is used.
- [ ] A failed request gives a `failed` capture with the error, as T-210 does.
- [ ] The capture keeps the "Recognition simulated on the emulator" label. On the emulator the disclosures (night run, Morning, Demo setup, the gallery permission reason) say each new image is sent to OpenAI; on the phone they are unchanged.
- [ ] Unit tests for the request body, the answer, the no-text mark, the scaling and the choice. `devecocli build` and the unit tests pass.
- [ ] Checked on the emulator: a system screenshot with event text becomes a capture with the text read, and a night run makes a plan or task of it.

## Out of scope
Sending images on the phone; reading the call log; the demo-image action.

## Pointers
`services/understanding/OpenAiProtocol.ets`, `RecognizerChoice.ets`, `GalleryIngest.ets`;
the decision of 2026-11-29 in `docs/DECISIONS.md` that this reverses for the emulator.
