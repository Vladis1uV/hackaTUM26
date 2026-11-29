import { AmbientBackground } from '../components/Ambient';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Capture } from '../model/Capture';
import { Item, PlanGroup } from '../model/Item';
import { CalendarService } from '../services/CalendarService';
import { ItemCard, ItemCardActions } from '../components/ItemCard';
import { copyItems, itemAsSuggestion, itemCapture } from '../components/ItemFormat';
import { readableStart } from '../components/FeedFormat';
import { EmptyState, ScreenHeader, Toast } from '../components/Parts';
import { ICON_MOON } from '../components/Icon';
import { GroupedPlans, markDone, plansByGroup, remindLater } from '../services/actions/Ranking';
import { AppStores } from './AppStores';
import { groupName, planCountText } from './PlansPage';

const TAG: string = 'PlanGroupPage';
/** How long a message stays at the bottom of the screen. */
const TOAST_MS: number = 4000;

function errorMessage(e: Object): string {
  const message: string | undefined = (e as Error).message;
  return message !== undefined && message.length > 0 ? message : JSON.stringify(e);
}

/** The plans of one group, ranked; each has Done and Remind later, which can be undone. */
@Component
export struct PlanGroupPage {
  @Consume('items') items: Item[];
  @Consume('inbox') captures: Capture[];
  /** The app's navigation stack. */
  pages: NavPathStack | undefined = undefined;
  /** The stores of the Home page; Done and Remind later are saved at once. */
  stores: AppStores | undefined = undefined;
  /** The group shown, a `PlanGroup`. */
  group: string = 'other';

  @State busyId: string = '';
  /** Ids of the items added to the calendar while this screen is open. */
  @State inCalendar: string[] = [];
  @State toast: ResourceStr = '';
  @State toastCanUndo: boolean = false;

  private readonly calendar: CalendarService = new CalendarService();
  /** The items as they were before the last Done or Remind later, for Undo. */
  private undoItems: Item[] | undefined = undefined;
  private toastTimer: number = -1;

  aboutToDisappear(): void {
    clearTimeout(this.toastTimer);
  }

  private showToast(message: ResourceStr, canUndo: boolean): void {
    clearTimeout(this.toastTimer);
    this.toast = message;
    this.toastCanUndo = canUndo;
    this.toastTimer = setTimeout(() => {
      this.toast = '';
      this.toastCanUndo = false;
    }, TOAST_MS);
  }

  private plans(): Item[] {
    const found: GroupedPlans | undefined =
      plansByGroup(this.items).find((g: GroupedPlans) => g.group === this.group);
    return found === undefined ? [] : found.plans;
  }

  private save(items: Item[]): boolean {
    try {
      if (this.stores === undefined) {
        throw new Error('The tasks and plans cannot be saved on this device.');
      }
      this.stores.items.save(items);
      return true;
    } catch (e) {
      hilog.error(0x0001, TAG, 'saving the items failed: %{public}s', JSON.stringify(e));
      this.showToast(errorMessage(e as Object), false);
      return false;
    }
  }

  /**
   * Applies Done or Remind later to a copy of the items and saves it. The items on screen
   * change only when the save worked, and the earlier state is kept for Undo.
   */
  private act(item: Item, change: (items: Item[], id: string) => boolean, message: ResourceStr): void {
    const before: Item[] = copyItems(this.items);
    const next: Item[] = copyItems(this.items);
    if (!change(next, item.id) || !this.save(next)) {
      return;
    }
    this.undoItems = before;
    this.items = next;
    this.showToast(message, true);
  }

  private undo(): void {
    const earlier: Item[] | undefined = this.undoItems;
    if (earlier === undefined) {
      return;
    }
    if (this.save(earlier)) {
      this.items = earlier;
      this.undoItems = undefined;
      clearTimeout(this.toastTimer);
      this.toast = '';
      this.toastCanUndo = false;
    }
  }

  private async addToCalendar(item: Item): Promise<void> {
    if (this.busyId !== '' || item.start.length === 0) {
      return;
    }
    this.busyId = item.id;
    try {
      const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      await this.calendar.addEvent(context, itemAsSuggestion(item));
      this.inCalendar = this.inCalendar.concat([item.id]);
      this.showToast($r('app.string.toast_calendar', readableStart(item.start)), false);
    } catch (e) {
      hilog.error(0x0001, TAG, 'adding the event failed: %{public}s', JSON.stringify(e));
      this.showToast(errorMessage(e as Object), false);
    } finally {
      this.busyId = '';
    }
  }

  private cardKey(item: Item): string {
    return `${item.id}|${item.status}|${item.adjust}|${item.importance}|${this.busyId !== ''}|` +
      `${this.inCalendar.includes(item.id)}`;
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.Bottom }) {
        AmbientBackground()
        Column() {
          ScreenHeader(groupName(this.group as PlanGroup), () => {
            if (this.pages !== undefined && this.busyId === '') {
              this.pages.pop();
            }
          })

          if (this.plans().length === 0) {
            Column() {
              Blank()
              EmptyState(ICON_MOON, $r('app.string.group_empty_title'), $r('app.string.group_empty_text'))
              Blank()
              Blank()
            }
            .id('groupEmpty')
            .width('100%')
            .layoutWeight(1)
          } else {
            Text(planCountText(this.plans().length))
              .id('groupCount')
              .fontSize(14)
              .lineHeight(20)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
              .padding({ left: 24, right: 24, bottom: 8 })
            List({ space: 12 }) {
              ForEach(this.plans(), (item: Item) => {
                ListItem() {
                  ItemCard(item, itemCapture(item, this.captures), this.busyId !== '',
                    this.inCalendar.includes(item.id), {
                      onDone: () => {
                        this.act(item, markDone, $r('app.string.toast_done', item.title));
                      },
                      onRemindLater: () => {
                        this.act(item, remindLater, $r('app.string.toast_later_plan', item.title));
                      },
                      onAddToCalendar: () => {
                        this.addToCalendar(item);
                      }
                    } as ItemCardActions)
                }
              }, (item: Item) => this.cardKey(item))
            }
            .id('plansList')
            .width('100%')
            .layoutWeight(1)
            .padding({ left: 16, right: 16 })
            .contentStartOffset(8)
            .contentEndOffset(88)
            .scrollBar(BarState.Off)
            .edgeEffect(EdgeEffect.Spring)
          }
        }
        .width('100%')
        .height('100%')

        if (this.toast !== '') {
          Toast(this.toast, this.toastCanUndo, () => {
            this.undo();
          })
        }
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.bg_base'))
    .onBackPressed(() => this.busyId !== '')
  }
}
