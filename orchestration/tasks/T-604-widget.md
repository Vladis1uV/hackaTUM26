# T-604 The widget: suggestions on the home screen, like a system card

- Track: ui
- Owner: @Vladis1uV
- Status: blocked by T-603
- Depends on: T-603. The first acceptance item (what the emulator can do) can start at once.

## Goal
A home-screen service widget shows the open suggestions with the highest `unusual` and their
buttons, and looks like a card of the system rather than of a third-party app. The person
never has to open the app.

## Paths
`entry/src/main/ets/widget/` (the card), `entry/src/main/ets/formability/` (the
`FormExtensionAbility`), `entry/src/main/resources/base/profile/form_config.json`,
`entry/src/main/module.json5`, `services/CalendarService.ets`, `data/SuggestionStore.ets`
(status changes only), tests for the card data under `entry/src/test/ui/`.

## Acceptance
- [ ] **First, on the emulator, and recorded in `PLATFORM_FACTS.md`:** is there a browser, a calendar app, and an app that opens `tel:`? Can a widget button (`postCardAction`) add a Calendar Kit event without opening our UI, open a link, and open the Phone app with a number? For each that does not work, the fallback is opening a small page of our app that does it.
- [ ] Sizes 2×4 and 4×4. Shows up to `WIDGET_LIMIT` suggestions: title, the "why" line, and the buttons from the fields (Add to calendar, Look it up, Call back, Dismiss). With none: one quiet line ("Nothing unusual today").
- [ ] Look: a system-style card (neutral surface, system font sizes, no app branding beyond a small name). A small "demo" mark is visible while demo data is loaded.
- [ ] The widget refreshes right after a night run and after any button (`formProvider.updateForm`); widget ids are kept so a run can update every placed widget.
- [ ] Add to calendar creates the event with title, start, end and place, then marks the suggestion `done`. Look it up opens a search for `searchQuery` (the engine is one constant). Call back opens the Phone app with the number and marks `done`. Dismiss marks `dismissed`.
- [ ] `devecocli build` passes.
- [ ] Checked on: emulator: the widget placed on the home screen, a night run filling it, and each button doing its job (screenshots in the report).

## Out of scope
The night run itself; notifications; a lock-screen widget.

## Pointers
HarmonyOS ArkTS service widgets (Form Kit): `FormExtensionAbility`, `formBindingData`,
`formProvider.updateForm`, `postCardAction` (router / message / call). `services/CalendarService.ets`.
`orchestration/CONTRACTS.md`, CP-05 rules for buttons and status.
