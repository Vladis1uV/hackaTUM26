import { Capture } from '../model/Capture';

function twoDigits(value: number): string {
  return value < 10 ? `0${value}` : `${value}`;
}

/** Local time of day, e.g. 09:05. */
export function timeOfDay(millis: number): string {
  const date: Date = new Date(millis);
  return `${twoDigits(date.getHours())}:${twoDigits(date.getMinutes())}`;
}

/** One saved item in the Today list: where it came from, when, and its text. */
@Builder
export function CaptureRow(capture: Capture) {
  Column({ space: 4 }) {
    Row({ space: 8 }) {
      Text(capture.source === 'photo' ? $r('app.string.source_photo') : $r('app.string.source_note'))
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.secondary_text'))
      Text(timeOfDay(capture.createdAt))
        .fontSize(13)
        .fontColor($r('app.color.secondary_text'))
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
