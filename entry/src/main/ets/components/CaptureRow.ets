import { Capture } from '../model/Capture';
import { DemoChip } from './DemoChip';

function twoDigits(value: number): string {
  return value < 10 ? `0${value}` : `${value}`;
}

/** Local time of day, e.g. 09:05, with the date in front when it is not today. */
function when(millis: number): string {
  const date: Date = new Date(millis);
  const time: string = `${twoDigits(date.getHours())}:${twoDigits(date.getMinutes())}`;
  if (date.toDateString() === new Date().toDateString()) {
    return time;
  }
  return `${date.getFullYear()}-${twoDigits(date.getMonth() + 1)}-${twoDigits(date.getDate())} ${time}`;
}

/** One saved item (Today list, demo history): where it came from, when, and its text. */
@Builder
export function CaptureRow(capture: Capture) {
  Column({ space: 4 }) {
    Row({ space: 8 }) {
      Text(capture.source === 'photo' ? $r('app.string.source_photo') : $r('app.string.source_note'))
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.secondary_text'))
      Text(when(capture.createdAt))
        .fontSize(13)
        .fontColor($r('app.color.secondary_text'))
      DemoChip(capture)
    }

    Text(capture.text)
      .fontSize(16)
      .fontColor($r('app.color.primary_text'))
      .maxLines(4)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
  }
  .width('100%')
  .alignItems(HorizontalAlign.Start)
  .padding(12)
  .borderRadius(12)
  .backgroundColor($r('app.color.card_background'))
}
