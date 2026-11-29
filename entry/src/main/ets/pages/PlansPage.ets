import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Capture } from '../model/Capture';
import { Item, PlanGroup } from '../model/Item';
import { CalendarService } from '../services/CalendarService';
import { ItemRow, ItemRowActions } from '../components/ItemRow';
import { itemAsSuggestion, itemRecognitionSimulated, itemSource } from '../components/ItemFormat';
import { GroupedPlans, markDone, plansByGroup, remindLater } from '../services/actions/Ranking';
import { AppStores } from './AppStores';

const TAG: string = 'PlansPage';

function errorMessage(e: Object): string {
  const message: string | undefined = (e as Error).message;
  return message !== undefined && message.length > 0 ? message : JSON.stringify(e);
}

/** The readable name of a plan group. */
export function groupName(group: PlanGroup): Resource {
  switch (group) {
    case 'concerts':
      return $r('app.string.group_concerts');
    case 'films':
      return $r('app.string.group_films');
    case 'games':
      return $r('app.string.group_games');
    case 'cooking':
      return $r('app.string.group_cooking');
    case 'reading':
      return $r('app.string.group_reading');
    case 'trips':
      return $r('app.string.group_trips');
    case 'shopping':
      return $r('app.string.group_shopping');
    case 'sport':
      return $r('app.string.group_sport');
    case 'learning':
      return $r('app.string.group_learning');
    default:
      return $r('app.string.group_other');
  }
}

/** Plans by group. A group opens in place to its plans, ranked; each plan has Done and Remind later. */
@Component
export struct PlansPage {
  @Consume('items') items: Item[];
  @Consume('inbox') captures: Capture[];
  /** The stores of the Today page; Done and Remind later are saved at once. */
  stores: AppStores | undefined = undefined;

  /** The group that is open; empty when all are closed. */
  @State openGroup: string = '';
  @State busyId: string = '';
  @State rowNoteId: string = '';
  @State rowNote: ResourceStr = '';
  @State notice: ResourceStr = '';
  @State noticeIsError: boolean = false;

  private readonly calendar: CalendarService = new CalendarService();

  private groups(): GroupedPlans[] {
    return plansByGroup(this.items);
  }

  /** Saves and redraws after an item changed; true when it was saved. */
  private changed(): boolean {
    this.items = this.items.slice();
    try {
      if (this.stores === undefined) {
        throw new Error('The tasks and plans cannot be saved on this device.');
      }
      this.stores.items.save(this.items);
      return true;
    } catch (e) {
      hilog.error(0x0001, TAG, 'saving the items failed: %{public}s', JSON.stringify(e));
      this.notice = errorMessage(e as Object);
      this.noticeIsError = true;
      return false;
    }
  }

  private done(item: Item): void {
    if (markDone(this.items, item.id) && this.changed()) {
      this.notice = $r('app.string.item_done_notice', item.title);
      this.noticeIsError = false;
    }
  }

  private remindLater(item: Item): void {
    if (remindLater(this.items, item.id) && this.changed()) {
      this.notice = $r('app.string.item_later_plan_notice', item.title);
      this.noticeIsError = false;
    }
  }

  private async addToCalendar(item: Item): Promise<void> {
    if (this.busyId !== '' || item.start.length === 0) {
      return;
    }
    this.busyId = item.id;
    this.rowNoteId = item.id;
    this.rowNote = '';
    try {
      const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      await this.calendar.addEvent(context, itemAsSuggestion(item));
      this.rowNote = $r('app.string.item_added_to_calendar');
    } catch (e) {
      hilog.error(0x0001, TAG, 'adding the event failed: %{public}s', JSON.stringify(e));
      this.rowNote = errorMessage(e as Object);
    } finally {
      this.busyId = '';
    }
  }

  private rowKey(item: Item): string {
    const note: string = this.rowNoteId === item.id ? JSON.stringify(this.rowNote) : '';
    return `${item.id}|${item.status}|${item.adjust}|${this.busyId !== ''}|${note}`;
  }

  @Builder
  groupHeader(g: GroupedPlans) {
    Row() {
      Text(groupName(g.group))
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.primary_text'))
        .layoutWeight(1)
      Text(`${g.plans.length}`)
        .fontSize(15)
        .fontColor($r('app.color.secondary_text'))
        .margin({ right: 8 })
      Text(this.openGroup === g.group ? '−' : '+')
        .fontSize(20)
        .fontColor($r('app.color.secondary_text'))
    }
    .id(`group-${g.group}`)
    .width('100%')
    .padding(14)
    .borderRadius(12)
    .backgroundColor($r('app.color.card_background'))
    .onClick(() => {
      this.openGroup = this.openGroup === g.group ? '' : g.group;
    })
  }

  build() {
    NavDestination() {
      List({ space: 8 }) {
        if (this.notice !== '') {
          ListItem() {
            Text(this.notice)
              .id('plansNotice')
              .fontSize(14)
              .fontColor(this.noticeIsError ? $r('app.color.error_text') : $r('app.color.secondary_text'))
              .width('100%')
          }
        }
        if (this.groups().length === 0) {
          ListItem() {
            Text($r('app.string.plans_empty'))
              .fontSize(14)
              .fontColor($r('app.color.secondary_text'))
              .width('100%')
          }
        }
        ForEach(this.groups(), (g: GroupedPlans) => {
          ListItem() {
            this.groupHeader(g)
          }
          if (this.openGroup === g.group) {
            ForEach(g.plans, (item: Item) => {
              ListItem() {
                ItemRow(item, itemSource(item, this.captures), itemRecognitionSimulated(item, this.captures),
                  this.busyId !== '',
                  this.rowNoteId === item.id ? this.rowNote : '', {
                    onDone: () => {
                      this.done(item);
                    },
                    onRemindLater: () => {
                      this.remindLater(item);
                    },
                    onAddToCalendar: () => {
                      this.addToCalendar(item);
                    }
                  } as ItemRowActions)
              }
            }, (item: Item) => this.rowKey(item))
          }
        }, (g: GroupedPlans) => `${g.group}|${g.plans.length}|${this.openGroup === g.group}|` +
          g.plans.map((p: Item) => p.id).join(','))
      }
      .id('plansList')
      .width('100%')
      .height('100%')
      .padding(16)
    }
    .title($r('app.string.plans_title'))
    .backgroundColor($r('app.color.page_background'))
  }
}
