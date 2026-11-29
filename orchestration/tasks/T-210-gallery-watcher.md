# T-210 Gallery watcher: a new photo becomes a capture by itself

- Track: actions
- Owner: @TalaMoana
- Status: blocked by T-110, T-501
- Depends on: T-110 (the recognizer), T-501 (the system build and the gallery permission).

## Goal
On the system build, when a new photo or screenshot appears in the gallery, the app notices
it, recognises its text and adds it to the inbox as a capture, with no button press. The
manual picker is gone on this build.

## Paths
`entry/src/main/ets/services/actions/GalleryWatcher.ets`, wiring in the ability or the page
it belongs to, tests under `entry/src/test/actions/`. The screen change (removing the picker,
showing the new captures) is T-006; this task provides the service it calls.

## Acceptance
- [ ] `GalleryWatcher` registers `photoAccessHelper.registerChange('file://media/Photo', true, cb)` and, on `NotifyType.NOTIFY_ADD`, for each new uri: reads the asset, runs the `Recognizer` from T-110, and creates a `Capture` (source `photo` or `screenshot`) with the recognised text, added through `CaptureStore`. It does not double-add a uri it has already ingested.
- [ ] A capture whose text came from the simulated recognizer carries a flag or marker so the UI can label it "recognition simulated on the emulator". The capture's own content is still real (it is a real gallery asset).
- [ ] `start(context)` and `stop()` register and unregister the listener; the listener is removed when the watcher stops, so there is no leak. It works while the app is in the foreground; background survival is out of scope.
- [ ] If recognition throws, the capture is still created with status `failed` and the error message, as the digest path does today; the watcher never throws to its caller.
- [ ] Unit tests with a fake recognizer and a fake change event cover: an add becomes a capture; a duplicate uri is ignored; a recognition failure yields a `failed` capture. `node scripts/unit-test.mjs` and `devecocli build` pass.
- [ ] Checked on: the emulator, system build. Add a photo to the gallery (a system screenshot, or `hdc file send` into the gallery folder); it appears in the app's inbox within a second or two, with simulated text and the simulated label. Record how the photo was added.

## Out of scope
The screens (T-006), real OCR (that is T-110's Vision Kit path on the phone), the night run
(it already reads captures with status `new`).

## Pointers
`orchestration/PLATFORM_FACTS.md` ("registerChange ... fires on a new photo"); `model/Capture.ets`;
`data/CaptureStore.ets`; the recognizer contract from T-110.
