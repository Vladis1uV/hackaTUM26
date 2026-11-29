import { Capture, CaptureSource } from '../model/Capture';
import { Item, itemRank } from '../model/Item';
import { readableStart, shortDayTime } from './FeedFormat';
import { DemoMark, ImportanceChip, SimulatedChip } from './Chips';
import { Icon, ICON_CALENDAR, ICON_CHECK, ICON_CHEVRON, ICON_MINUS, ICON_MOON } from './Icon';
import { sourceIcon } from './Parts';

/** A task or plan ranked at least this high carries the "Important" chip. */
export const IMPORTANT_FROM: number = 0.8;

/** What a task or plan card can ask its page to do. */
export interface ItemCardActions {
  onDone: () => void;
  onRemindLater: () => void;
  onAddToCalendar: () => void;
}

function fromText(source: CaptureSource): Resource {
  switch (source) {
    case 'photo':
      return $r('app.string.from_photo');
    case 'screenshot':
      return $r('app.string.from_screenshot');
    case 'note':
      return $r('app.string.from_note');
    case 'call':
      return $r('app.string.from_call');
    case 'message':
      return $r('app.string.from_message');
  }
}

/** Where the item came from, with the demo and simulated labels. */
@Builder
function sourceLine(item: Item, capture: Capture | undefined) {
  Row({ space: 4 }) {
    if (capture !== undefined) {
      Icon(sourceIcon(capture.source), 14, $r('app.color.text_secondary'), 2)
      Text(fromText(capture.source))
        .fontSize(12)
        .lineHeight(16)
        .fontColor($r('app.color.text_secondary'))
      Text(`· ${shortDayTime(capture.createdAt)}`)
        .fontSize(12)
        .lineHeight(16)
        .fontColor($r('app.color.text_secondary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .flexShrink(1)
    }
    if (item.demo === true) {
      DemoMark()
    }
    if (capture !== undefined && capture.recognitionSimulated === true) {
      SimulatedChip()
    }
  }
  .width('100%')
}

/**
 * The card of one task or plan: where it came from, title, one line of detail, the date when
 * there is one, then Done and Remind later. The calendar row exists only for an item with a
 * date: "Add to calendar", or "Added to calendar" once `inCalendar` is true. `capture` is the
 * capture the item came from, undefined when it has none (demo data).
 */
@Builder
export function ItemCard(item: Item, capture: Capture | undefined, busy: boolean, inCalendar: boolean,
  actions: ItemCardActions) {
  Column({ space: 12 }) {
    Column({ space: 4 }) {
      if (capture !== undefined || item.demo === true) {
        sourceLine(item, capture)
      }
      Row({ space: 8 }) {
        Text(item.title)
          .fontSize(16)
          .lineHeight(22)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        if (itemRank(item) >= IMPORTANT_FROM) {
          ImportanceChip()
        }
      }
      .width('100%')

      if (item.detail.length > 0) {
        Text(item.detail)
          .fontSize(14)
          .lineHeight(20)
          .fontColor($r('app.color.text_secondary'))
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }
      if (item.start.length > 0) {
        Row({ space: 4 }) {
          Icon(ICON_CALENDAR, 14, $r('app.color.text_primary'), 2)
          Text(readableStart(item.start))
            .fontSize(12)
            .lineHeight(16)
            .fontColor($r('app.color.text_primary'))
        }
        .width('100%')
        .margin({ top: 4 })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)

    Row({ space: 8 }) {
      Button($r('app.string.item_done'))
        .height(44)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_on_accent'))
        .backgroundColor($r('app.color.accent'))
        .enabled(!busy)
        .layoutWeight(1)
        .onClick(() => actions.onDone())
      Button($r('app.string.item_remind_later'))
        .height(44)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.accent'))
        .backgroundColor($r('app.color.accent_soft'))
        .enabled(!busy)
        .layoutWeight(1)
        .onClick(() => actions.onRemindLater())
    }
    .width('100%')

    if (item.start.length > 0 && inCalendar) {
      Row({ space: 8 }) {
        Icon(ICON_CHECK, 18, $r('app.color.state_understood'), 2)
        Text($r('app.string.item_in_calendar'))
          .fontSize(14)
          .lineHeight(20)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.state_understood'))
      }
      .height(44)
      .margin({ top: -4 })
    } else if (item.start.length > 0) {
      Button({ type: ButtonType.Capsule }) {
        Row({ space: 8 }) {
          Icon(ICON_CALENDAR, 18, $r('app.color.accent'), 1.75)
          Text($r('app.string.item_add_to_calendar'))
            .fontSize(14)
            .lineHeight(20)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.accent'))
        }
      }
      .width('100%')
      .height(44)
      .margin({ top: -4 })
      .backgroundColor(Color.Transparent)
      .enabled(!busy)
      .onClick(() => actions.onAddToCalendar())
    }
  }
  .width('100%')
  .padding(16)
  .borderRadius(24)
  .backgroundColor($r('app.color.bg_surface'))
  .shadow({ radius: 20, color: $r('app.color.shadow_1'), offsetY: 6 })
}

/** A heading above a list of cards, such as "From last night". */
@Builder
export function SectionHeading(title: ResourceStr) {
  Text(title)
    .fontSize(12)
    .lineHeight(16)
    .fontWeight(FontWeight.Medium)
    .fontColor($r('app.color.text_secondary'))
    .width('100%')
    .padding({ left: 8, right: 8, top: 4 })
}

/** One of the plan groups on the Plans screen: its name and how many plans it holds. */
@Builder
export function PlanGroupTile(id: string, name: ResourceStr, count: ResourceStr, onOpen: () => void) {
  Column({ space: 2 }) {
    Text(name)
      .fontSize(16)
      .lineHeight(22)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('app.color.text_primary'))
    Text(count)
      .fontSize(12)
      .lineHeight(16)
      .fontColor($r('app.color.text_secondary'))
  }
  .id(id)
  .width('100%')
  .height(76)
  .padding({ left: 16, right: 16 })
  .alignItems(HorizontalAlign.Start)
  .justifyContent(FlexAlign.Center)
  .borderRadius(16)
  .backgroundColor($r('app.color.bg_surface'))
  .shadow({ radius: 20, color: $r('app.color.shadow_1'), offsetY: 6 })
  .clickEffect({ level: ClickEffectLevel.LIGHT })
  .onClick(() => onOpen())
}

/**
 * What a capture's outcome row shows: an open task or plan (the row leads to it), one that is
 * already done, nothing, or a capture that still waits for a run.
 */
export type OutcomeKind = 'item' | 'done' | 'nothing' | 'waiting';

function outcomeIcon(kind: OutcomeKind): string {
  if (kind === 'item' || kind === 'done') {
    return ICON_CHECK;
  }
  return kind === 'waiting' ? ICON_MOON : ICON_MINUS;
}

/** What a capture became: a task, a plan, or nothing. Only an open item's row leads somewhere, through `onOpen`. */
@Builder
export function OutcomeRow(kind: OutcomeKind, label: ResourceStr, title: ResourceStr, onOpen: () => void) {
  Row({ space: 12 }) {
    Column() {
      Icon(outcomeIcon(kind), 20, kind === 'item' ? $r('app.color.state_understood') :
        $r('app.color.text_secondary'), 2)
    }
    .width(44)
    .height(44)
    .justifyContent(FlexAlign.Center)
    .borderRadius(12)
    .backgroundColor($r('app.color.bg_field'))

    Column({ space: 2 }) {
      Text(label)
        .fontSize(12)
        .lineHeight(16)
        .fontColor($r('app.color.text_secondary'))
      Text(title)
        .fontSize(14)
        .lineHeight(20)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)

    if (kind === 'item') {
      Icon(ICON_CHEVRON, 20, $r('app.color.text_secondary'), 1.75)
    }
  }
  .width('100%')
  .constraintSize({ minHeight: 72 })
  .padding({ left: 16, right: 16, top: 12, bottom: 12 })
  .borderRadius(16)
  .backgroundColor($r('app.color.bg_surface'))
  .shadow({ radius: 20, color: $r('app.color.shadow_1'), offsetY: 6 })
  .onClick(() => {
    if (kind === 'item') {
      onOpen();
    }
  })
}
