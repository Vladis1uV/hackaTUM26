import { Capture } from '../model/Capture';
import { captureState, clock, firstLine } from './FeedFormat';
import { DemoMark, SimulatedChip } from './Chips';
import { Icon, ICON_CHEVRON, ICON_MOON, ICON_SUN } from './Icon';
import { SourceIcon, sourceLabel, StateIndicator } from './Parts';
import { FONT_DISPLAY, Sheen } from './Ambient';

/**
 * The wide button that opens the morning digest. `badge` is the number of fresh tasks, shown
 * as a round count; 0 hides it.
 */
@Builder
export function MorningButton(subtitle: ResourceStr, badge: number, onOpen: () => void) {
  Stack({ alignContent: Alignment.Start }) {
    Sheen()
    Row({ space: 12 }) {
      Icon(ICON_SUN, 24, $r('app.color.text_on_accent'), 1.75)
      Column() {
        Text($r('app.string.morning_button'))
          .fontFamily(FONT_DISPLAY)
          .fontSize(16)
          .lineHeight(22)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_on_accent'))
        Text(subtitle)
          .id('morningSubtitle')
          .fontSize(12)
          .lineHeight(16)
          .fontColor($r('app.color.text_on_accent'))
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (badge > 0) {
        Text(`${badge}`)
          .id('morningBadge')
          .fontSize(12)
          .lineHeight(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.accent'))
          .textAlign(TextAlign.Center)
          .backgroundColor($r('app.color.text_on_accent'))
          .constraintSize({ minWidth: 24 })
          .height(24)
          .padding({ left: 8, right: 8 })
          .borderRadius(12)
      }
      Icon(ICON_CHEVRON, 20, $r('app.color.text_on_accent'), 1.75)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16 })
  }
  .id('openMorning')
  .width('100%')
  .height(64)
  .borderRadius(24)
  .clip(true)
  .linearGradient({
    angle: 90,
    colors: [[$r('app.color.dawn_start'), 0], [$r('app.color.dawn_end'), 1]]
  })
  .shadow({ radius: 20, color: $r('app.color.shadow_1'), offsetY: 6 })
  .clickEffect({ level: ClickEffectLevel.LIGHT })
  .onClick(() => onOpen())
}

/** The demo trigger of the overnight run. The dashed outline and the chip say it is a simulation. */
@Builder
export function SimulateNightControl(enabled: boolean, onRun: () => void) {
  Row({ space: 12 }) {
    Icon(ICON_MOON, 20, $r('app.color.text_secondary'), 1.75)
    Column() {
      Text($r('app.string.simulate_night'))
        .fontSize(14)
        .lineHeight(20)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
      Text($r('app.string.simulate_night_caption'))
        .fontSize(12)
        .lineHeight(16)
        .fontColor($r('app.color.text_secondary'))
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)

    SimulatedChip()
  }
  .id('runNight')
  .width('100%')
  .constraintSize({ minHeight: 56 })
  .padding({ left: 16, right: 16, top: 8, bottom: 8 })
  .borderRadius(16)
  .borderWidth(1)
  .borderStyle(BorderStyle.Dashed)
  .borderColor($r('app.color.border_subtle'))
  .opacity(enabled ? 1 : 0.4)
  .clickEffect({ level: ClickEffectLevel.LIGHT })
  .onClick(() => {
    if (enabled) {
      onRun();
    }
  })
}

/** The heading of a day in the feed. */
@Builder
export function DayHeading(label: string) {
  Text(label)
    .fontSize(12)
    .lineHeight(16)
    .fontWeight(FontWeight.Medium)
    .fontColor($r('app.color.text_secondary'))
    .width('100%')
    .padding({ left: 4, right: 4, top: 12, bottom: 4 })
}

/** One saved thing on Home: where it came from, its first line, its state and the time. */
@Builder
export function FeedRow(capture: Capture, onOpen: () => void) {
  Row({ space: 12 }) {
    SourceIcon(capture.source)
    Column({ space: 2 }) {
      Text(firstLine(capture.text).length > 0 ? firstLine(capture.text) : sourceLabel(capture.source))
        .fontSize(14)
        .lineHeight(20)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      StateIndicator(captureState(capture))
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)

    Column({ space: 4 }) {
      Text(clock(capture.createdAt))
        .fontSize(12)
        .lineHeight(16)
        .fontColor($r('app.color.text_secondary'))
      if (capture.demo === true) {
        DemoMark()
      }
    }
    .alignItems(HorizontalAlign.End)
  }
  .width('100%')
  .constraintSize({ minHeight: 64 })
  .padding({ top: 8, bottom: 8 })
  .onClick(() => onOpen())
}
