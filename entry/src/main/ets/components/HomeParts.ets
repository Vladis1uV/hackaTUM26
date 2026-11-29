import { Capture } from '../model/Capture';
import { captureState, clock, firstLine } from './FeedFormat';
import { RecognitionChip } from './Chips';
import { SourceIcon, sourceLabel, StateIndicator } from './Parts';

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
