import { Capture } from '../model/Capture';
import { canAddToCalendar, suggestionWhen } from './DigestFormat';
import { DemoChip } from './DemoChip';
import { standsOut } from '../services/actions/Rarity';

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
    DemoChip(capture)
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
      if (capture.suggestion.rarityReason !== undefined && capture.suggestion.rarityReason.length > 0) {
        // Why this item is (or is not) unusual for the user; the unusual ones are listed first.
        Text(capture.suggestion.rarityReason)
          .fontSize(14)
          .fontWeight(standsOut(capture.suggestion.rarity ?? 0) ? FontWeight.Medium : FontWeight.Normal)
          .fontColor(standsOut(capture.suggestion.rarity ?? 0) ?
            $r('app.color.stands_out_text') : $r('app.color.secondary_text'))
      }
      if (capture.suggestion.summary.length > 0) {
        Text(capture.suggestion.summary)
          .fontSize(14)
          .fontColor($r('app.color.secondary_text'))
      }

      if (capture.status === 'digested') {
        // Calls and messages are followed up, not scheduled, so the calendar hint would only be noise there.
        if (!canAddToCalendar(capture.suggestion) && capture.suggestion.kind !== 'call' &&
          capture.suggestion.kind !== 'message') {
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
