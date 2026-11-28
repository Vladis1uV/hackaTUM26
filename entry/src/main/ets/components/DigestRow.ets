import { Capture } from '../model/Capture';
import { canAddToCalendar, suggestionWhen } from './DigestFormat';

/** What a row of the digest can ask its page to do. */
export interface DigestRowActions {
  onAccept: () => void;
  onDismiss: () => void;
  onRetry: () => void;
}

@Builder
function detailLine(label: ResourceStr, value: string, empty: ResourceStr) {
  Row({ space: 6 }) {
    Text(label)
      .fontSize(13)
      .fontColor($r('app.color.secondary_text'))
    if (value.length > 0) {
      Text(value)
        .fontSize(14)
        .fontColor($r('app.color.primary_text'))
    } else {
      Text(empty)
        .fontSize(14)
        .fontColor($r('app.color.secondary_text'))
    }
  }
}

/**
 * One capture in the morning digest. A digested capture shows title, date and place with
 * accept and dismiss; a failed one shows its error and a retry; a handled one shows what
 * happened to it.
 */
@Builder
export function DigestRow(capture: Capture, busy: boolean, rowError: string, actions: DigestRowActions) {
  Column({ space: 6 }) {
    if (capture.status === 'failed') {
      Text($r('app.string.digest_failed_title'))
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.primary_text'))
      Text(capture.text)
        .fontSize(13)
        .fontColor($r('app.color.secondary_text'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(capture.error ?? '')
        .fontSize(14)
        .fontColor($r('app.color.error_text'))
      Button($r('app.string.digest_retry'))
        .enabled(!busy)
        .onClick(() => actions.onRetry())
    } else if (capture.suggestion !== undefined) {
      Text(capture.suggestion.title.length > 0 ? capture.suggestion.title : capture.text)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.primary_text'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      detailLine($r('app.string.digest_when'), suggestionWhen(capture.suggestion), $r('app.string.digest_no_date'))
      detailLine($r('app.string.digest_where'), capture.suggestion.location, $r('app.string.digest_no_place'))
      if (capture.suggestion.summary.length > 0) {
        Text(capture.suggestion.summary)
          .fontSize(14)
          .fontColor($r('app.color.secondary_text'))
      }

      if (capture.status === 'digested') {
        if (!canAddToCalendar(capture.suggestion)) {
          Text($r('app.string.digest_not_actionable'))
            .fontSize(13)
            .fontColor($r('app.color.secondary_text'))
        }
        Row({ space: 8 }) {
          // Only an upcoming, dated suggestion can become a calendar event; Dismiss is always offered.
          if (canAddToCalendar(capture.suggestion)) {
            Button($r('app.string.digest_accept'))
              .enabled(!busy)
              .onClick(() => actions.onAccept())
          }
          Button($r('app.string.digest_dismiss'))
            .type(ButtonType.Capsule)
            .backgroundColor($r('app.color.secondary_button'))
            .fontColor($r('app.color.primary_text'))
            .enabled(!busy)
            .onClick(() => actions.onDismiss())
        }
      } else if (capture.status === 'added') {
        Text($r('app.string.digest_added'))
          .fontSize(14)
          .fontColor($r('app.color.secondary_text'))
      } else if (capture.status === 'dismissed') {
        Text($r('app.string.digest_dismissed'))
          .fontSize(14)
          .fontColor($r('app.color.secondary_text'))
      }
    }

    if (rowError.length > 0) {
      Text(rowError)
        .fontSize(14)
        .fontColor($r('app.color.error_text'))
    }
  }
  .width('100%')
  .alignItems(HorizontalAlign.Start)
  .padding(12)
  .borderRadius(12)
  .backgroundColor($r('app.color.card_background'))
}
