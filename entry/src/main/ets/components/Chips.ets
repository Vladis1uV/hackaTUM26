import { RecognitionSource } from '../model/Recognizer';

/**
 * A small upper-case label. A solid outline marks artificial data ("Demo"); a dashed outline
 * marks something simulated.
 */
@Builder
export function LabelChip(text: ResourceStr, dashed: boolean) {
  Text(text)
    .fontSize(10)
    .lineHeight(14)
    .fontWeight(FontWeight.Medium)
    .letterSpacing(0.4)
    .textCase(TextCase.UpperCase)
    .fontColor($r('app.color.text_secondary'))
    .padding({ left: 8, right: 8, top: 1, bottom: 1 })
    .borderRadius(4)
    .borderWidth(1)
    .borderStyle(dashed ? BorderStyle.Dashed : BorderStyle.Solid)
    .borderColor(dashed ? $r('app.color.text_secondary') : $r('app.color.border_subtle'))
}

/** Marks artificial data: the mock user's items, simulated calls and messages. */
@Builder
export function DemoMark() {
  LabelChip($r('app.string.label_demo'), false)
}

/** Marks something simulated: the night trigger, or text recognition on the emulator. */
@Builder
export function SimulatedChip() {
  LabelChip($r('app.string.label_simulated'), true)
}

/**
 * Where the text of an image came from, when it was not read on the device: "Simulated" for
 * the offline stub, "Text read by the cloud model (OpenAI)" on the emulator. Nothing otherwise.
 */
@Builder
export function RecognitionChip(source: RecognitionSource | undefined) {
  if (source === 'simulated') {
    SimulatedChip()
  } else if (source === 'cloud') {
    Text($r('app.string.label_recognition_cloud'))
      .id('recognitionCloud')
      .fontSize(10)
      .lineHeight(14)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('app.color.text_secondary'))
      .padding({ left: 8, right: 8, top: 1, bottom: 1 })
      .borderRadius(4)
      .borderWidth(1)
      .borderStyle(BorderStyle.Dashed)
      .borderColor($r('app.color.text_secondary'))
  }
}

/** The same label on the night gradient, where the theme's text colours do not apply. */
@Builder
export function SimulatedChipOnNight() {
  Text($r('app.string.label_simulated'))
    .fontSize(10)
    .lineHeight(14)
    .fontWeight(FontWeight.Medium)
    .letterSpacing(0.4)
    .textCase(TextCase.UpperCase)
    .fontColor($r('app.color.on_night'))
    .padding({ left: 8, right: 8, top: 1, bottom: 1 })
    .borderRadius(4)
    .borderWidth(1)
    .borderStyle(BorderStyle.Dashed)
    .borderColor($r('app.color.on_night_soft'))
}

/** Marks a task or plan the ranking puts near the top. */
@Builder
export function ImportanceChip() {
  Text($r('app.string.label_important'))
    .fontSize(10)
    .lineHeight(14)
    .fontWeight(FontWeight.Medium)
    .fontColor($r('app.color.accent'))
    .backgroundColor($r('app.color.accent_soft'))
    .padding({ left: 8, right: 8, top: 2, bottom: 2 })
    .borderRadius(999)
}
