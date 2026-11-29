import { CallRecord } from '../model/Calls';
import { Icon, ICON_CALL } from './Icon';
import { Capture } from '../model/Capture';
import { captureState, clock, firstLine } from './FeedFormat';
import { DemoMark, RecognitionChip } from './Chips';
import { SourceIcon, sourceLabel, StateIndicator } from './Parts';

/** One of today's calls on Home: the green call tile, who called, how it ended, the time. */
@Builder
export function CallRow(call: CallRecord) {
  Row({ space: 12 }) {
    Column() {
      Icon(ICON_CALL, 20, $r('app.color.on_night'), 1.75)
    }
    .width(44)
    .height(44)
    .justifyContent(FlexAlign.Center)
    .borderRadius(12)
    .linearGradient({ angle: 135, colors: [[$r('app.color.call_tile_start'), 0], [$r('app.color.call_tile_end'), 1]] })
    Column({ space: 2 }) {
      Text(call.name.length > 0 ? call.name : call.number)
        .fontSize(14)
        .lineHeight(20)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(call.state === 'missed' ? $r('app.string.call_missed') :
        (call.state === 'rejected' ? $r('app.string.call_rejected') : $r('app.string.call_answered')))
        .fontSize(12)
        .lineHeight(16)
        .fontColor(call.state === 'answered' ? $r('app.color.text_secondary') : $r('app.color.state_failed'))
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
    Column({ space: 4 }) {
      Text(clock(call.time))
        .fontSize(12)
        .lineHeight(16)
        .fontColor($r('app.color.text_secondary'))
      if (call.demo) {
        DemoMark()
      }
    }
    .alignItems(HorizontalAlign.End)
  }
  .width('100%')
  .constraintSize({ minHeight: 64 })
  .padding({ top: 8, bottom: 8 })
}

/** The heading above a day's captures in the Home feed. */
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

/** One capture in the Home feed: where it came from, its first line, its state, the time. */
@Builder
export function FeedRow(capture: Capture, onOpen: () => void) {
  Row({ space: 12 }) {
    SourceIcon(capture.source)
    Column({ space: 2 }) {
      Text(capture.label !== undefined ? capture.label :
        (firstLine(capture.text).length > 0 ? firstLine(capture.text) : sourceLabel(capture.source)))
        .fontSize(14)
        .lineHeight(20)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      StateIndicator(captureState(capture))
      RecognitionChip(capture.recognitionSource)
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)

    Column({ space: 4 }) {
      Text(clock(capture.createdAt))
        .fontSize(12)
        .lineHeight(16)
        .fontColor($r('app.color.text_secondary'))
    }
    .alignItems(HorizontalAlign.End)
  }
  .width('100%')
  .constraintSize({ minHeight: 64 })
  .padding({ top: 8, bottom: 8 })
  .onClick(() => onOpen())
}
