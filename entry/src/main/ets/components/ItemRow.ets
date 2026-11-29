import { CaptureSource } from '../model/Capture';
import { Item } from '../model/Item';
import { itemWhen } from './ItemFormat';
import { RecognitionSimulatedChip } from './CaptureRow';

/** What a task or plan row can ask its page to do. */
export interface ItemRowActions {
  onDone: () => void;
  onRemindLater: () => void;
  onAddToCalendar: () => void;
}

function sourceText(source: CaptureSource): Resource {
  switch (source) {
    case 'photo':
      return $r('app.string.source_photo');
    case 'screenshot':
      return $r('app.string.source_screenshot');
    case 'note':
      return $r('app.string.source_note');
    case 'call':
      return $r('app.string.source_call');
    case 'message':
      return $r('app.string.source_message');
  }
}

@Builder
function chip(text: ResourceStr, demo: boolean) {
  Text(text)
    .fontSize(12)
    .fontWeight(FontWeight.Medium)
    .fontColor(demo ? $r('app.color.demo_label_text') : $r('app.color.secondary_text'))
    .backgroundColor(demo ? $r('app.color.demo_label_background') : $r('app.color.secondary_button'))
    .borderRadius(6)
    .padding({ left: 6, right: 6, top: 2, bottom: 2 })
}

/**
 * One task or plan: title, detail, the date when there is one, and where it came from, with
 * Done and Remind later, and Add to calendar when it has a date. `note` is one line under
 * the buttons (an outcome or an error), empty for none. `recognitionSimulated` adds the label of
 * a capture whose text was simulated on the emulator.
 */
@Builder
export function ItemRow(item: Item, source: CaptureSource | undefined, recognitionSimulated: boolean, busy: boolean,
  note: ResourceStr, actions: ItemRowActions) {
  Column({ space: 6 }) {
    Row({ space: 6 }) {
      if (source !== undefined) {
        chip(sourceText(source), item.demo === true)
      }
      if (item.demo === true) {
        chip(source === 'call' || source === 'message' ? $r('app.string.label_simulated') :
          $r('app.string.label_demo_data'), true)
      }
    }
    if (recognitionSimulated) {
      RecognitionSimulatedChip()
    }

    Text(item.title)
      .fontSize(16)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('app.color.primary_text'))
      .maxLines(2)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
    if (item.detail.length > 0) {
      Text(item.detail)
        .fontSize(14)
        .fontColor($r('app.color.secondary_text'))
        .maxLines(3)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    if (item.start.length > 0) {
      Text(itemWhen(item.start))
        .fontSize(14)
        .fontColor($r('app.color.primary_text'))
    }

    Flex({ wrap: FlexWrap.Wrap }) {
      Button($r('app.string.item_done'))
        .enabled(!busy)
        .margin({ right: 8, bottom: 4 })
        .onClick(() => actions.onDone())
      Button($r('app.string.item_remind_later'))
        .backgroundColor($r('app.color.secondary_button'))
        .fontColor($r('app.color.primary_text'))
        .enabled(!busy)
        .margin({ right: 8, bottom: 4 })
        .onClick(() => actions.onRemindLater())
      if (item.start.length > 0) {
        Button($r('app.string.item_add_to_calendar'))
          .backgroundColor($r('app.color.secondary_button'))
          .fontColor($r('app.color.primary_text'))
          .enabled(!busy)
          .margin({ bottom: 4 })
          .onClick(() => actions.onAddToCalendar())
      }
    }

    if (note !== '') {
      Text(note)
        .fontSize(13)
        .fontColor($r('app.color.secondary_text'))
    }
  }
  .width('100%')
  .alignItems(HorizontalAlign.Start)
  .padding(12)
  .borderRadius(12)
  .backgroundColor($r('app.color.card_background'))
}
