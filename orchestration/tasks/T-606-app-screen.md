# T-606 The app screen: the list of suggestions and Demo setup

- Track: ui
- Owner: @Vladis1uV
- Status: blocked by T-604
- Depends on: T-604.

## Goal
Opening the app shows one screen: all open suggestions with the same buttons as the widget,
and below them what was seen today (captures and calls) in a quiet form. Demo setup stays
hidden behind its gesture. It looks like a system settings-style page, not a product.

## Paths
`entry/src/main/ets/pages/`, `entry/src/main/ets/components/`, `entry/src/main/resources/`.

## Acceptance
- [ ] One page: "Unusual for you" (open suggestions, by `unusual`), each with title, why, buttons; then "Seen today" (captures with a thumbnail and the first line of text, calls with name and state).
- [ ] The buttons share the code of the widget (T-604); a change on one shows on the other.
- [ ] Labels: demo data is marked; text read by the cloud model is marked as such; the Demo setup text says what goes to OpenAI (images, the day's texts and calls, 30 days of texts and call counts).
- [ ] The old screens' leftovers are gone (no tabs, no plan or morning vocabulary).
- [ ] `devecocli build` passes.
- [ ] Checked on: emulator (screenshots in the report).

## Out of scope
New behaviour.

## Pointers
`orchestration/SPEC.md`; T-604's card for the look and the button code.
