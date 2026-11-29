import { AmbientBackground, FONT_DISPLAY } from '../components/Ambient';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Capture } from '../model/Capture';
import { Item } from '../model/Item';
import { CalendarService } from '../services/CalendarService';
import { ItemCard, ItemCardActions, SectionHeading } from '../components/ItemCard';
import { copyItems, itemAsSuggestion, itemCapture } from '../components/ItemFormat';
import { longDay, readableStart } from '../components/FeedFormat';
import { BackButton, EmptyState, Toast } from '../components/Parts';
import { ICON_SUN } from '../components/Icon';
import { withDemoItems, withoutDemoItems } from '../data/DemoItems';
import { withoutDemoData } from '../data/DemoHistory';
import { markDone, MorningLists, morningLists, remindLater } from '../services/actions/Ranking';
import { AppStores } from './AppStores';
import { SETUP_ROUTE } from './Routes';
import { imagesGoToCloud } from '../components/BuildKind';

const TAG: string = 'MorningPage';
/** How long the title must be held to open the demo setup. */
const SETUP_PRESS_MS: number = 1500;
/** How long a message stays at the bottom of the screen. */
const TOAST_MS: number = 4000;

function errorMessage(e: Object): string {
  const message: string | undefined = (e as Error).message;
  return message !== undefined && message.length > 0 ? message : JSON.stringify(e);
}

/**
 * The morning: the tasks that matter, in two lists, "From last night" and "Earlier". Done and
 * Remind later can be undone while their message is on screen. Holding the greeting opens the
 * hidden demo setup. The night run itself is started on Home.
 */
@Component
export struct MorningPage {
  /** All tasks and plans, shared with the other screens. Reassigned after every change so cards redraw. */
  @Consume('items') items: Item[];
  /** The inbox, to show where an item came from. */
  @Consume('inbox') captures: Capture[];
  /** The app's navigation stack. */
  pages: NavPathStack | undefined = undefined;
  /** The stores of the Home page; every change is saved at once. */
  stores: AppStores | undefined = undefined;

  /** Id of the card whose calendar request is in flight; empty when none. */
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

  private lists(): MorningLists {
    return morningLists(this.items);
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

  private hasDemoItems(): boolean {
    return this.items.some((item: Item) => item.demo === true);
  }

  /** Loads the mock user's tasks and plans, or removes all demo data (items and captures). */
  private toggleDemo(): void {
    if (this.stores === undefined) {
      return;
    }
    const removing: boolean = this.hasDemoItems();
    const items: Item[] = removing ? withoutDemoItems(this.items) : withDemoItems(this.items, Date.now());
    const captures: Capture[] = removing ? withoutDemoData(this.captures) : this.captures;
    try {
      this.stores.saveItems(items);
      if (removing) {
        this.stores.saveCaptures(captures);
      }
    } catch (e) {
      hilog.error(0x0001, TAG, 'demo data change failed: %{public}s', JSON.stringify(e));
      this.showToast(errorMessage(e as Object), false);
      return;
    }
    this.items = items;
    this.captures = captures;
    this.undoItems = undefined;
    this.showToast(removing ? $r('app.string.demo_removed') : $r('app.string.morning_demo_loaded'), false);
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

  private back(): void {
    if (this.pages !== undefined && this.busyId === '') {
      this.pages.pop();
    }
  }

  /** Changes whenever a card's look changes, so ForEach rebuilds that card. */
  private cardKey(item: Item): string {
    const capture: Capture | undefined = itemCapture(item, this.captures);
    return `${item.id}|${item.status}|${item.snoozed}|${item.adjust}|${item.importance}|${this.busyId !== ''}|` +
      `${this.inCalendar.includes(item.id)}|${capture !== undefined && capture.recognitionSimulated === true}`;
  }

  @Builder
  card(item: Item) {
    ItemCard(item, itemCapture(item, this.captures), this.busyId !== '', this.inCalendar.includes(item.id), {
      onDone: () => {
        this.act(item, markDone, $r('app.string.toast_done', item.title));
      },
      onRemindLater: () => {
        this.act(item, remindLater, $r('app.string.toast_later_task', item.title));
      },
      onAddToCalendar: () => {
        this.addToCalendar(item);
      }
    } as ItemCardActions)
  }

  private thingsLine(count: number): ResourceStr {
    return count === 1 ? $r('app.string.morning_button_fresh_one') : $r('app.string.morning_button_fresh', count);
  }

  /** The date, the greeting (holding it opens the hidden demo setup) and what last night brought. */
  @Builder
  greeting() {
    Column({ space: 4 }) {
      Text($r('app.string.morning_greeting'))
        .id('morningTitle')
        .fontFamily(FONT_DISPLAY)
        .fontSize(28)
        .lineHeight(34)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .gesture(LongPressGesture({ duration: SETUP_PRESS_MS }).onAction(() => {
          if (this.pages !== undefined) {
            this.pages.pushPathByName(SETUP_ROUTE, null);
          }
        }))
      if (this.lists().fromLastNight.length > 0) {
        Text(this.thingsLine(this.lists().fromLastNight.length))
          .id('morningCount')
          .fontSize(14)
          .lineHeight(20)
          .fontColor($r('app.color.text_primary'))
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: 24, right: 24, bottom: 16 })
  }

  /** What is artificial or simulated here, and the switch for the demo data. */
  @Builder
  footer() {
    Column({ space: 8 }) {
      if (this.hasDemoItems()) {
        Text($r('app.string.morning_profile_label'))
          .id('profileLabel')
          .fontSize(12)
          .lineHeight(16)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
      }
      Text(imagesGoToCloud() ? $r('app.string.morning_model_note_emulator') : $r('app.string.morning_model_note'))
        .id('modelNote')
        .fontSize(12)
        .lineHeight(16)
        .fontColor($r('app.color.text_secondary'))
        .width('100%')
      Button(this.hasDemoItems() ? $r('app.string.demo_remove') : $r('app.string.morning_demo_load'))
        .id('demoToggle')
        .height(44)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.accent'))
        .backgroundColor(Color.Transparent)
        .enabled(this.busyId === '')
        .onClick(() => {
          this.toggleDemo();
        })
    }
    .width('100%')
    .padding({ left: 8, right: 8, top: 12 })
  }

  @Builder
  emptyMorning() {
    Column({ space: 16 }) {
      Blank()
      EmptyState(ICON_SUN, $r('app.string.morning_empty_title'), $r('app.string.morning_empty_text'))
      Button($r('app.string.back_to_home'))
        .id('backToHome')
        .height(48)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.accent'))
        .backgroundColor($r('app.color.accent_soft'))
        .padding({ left: 24, right: 24 })
        .onClick(() => {
          this.back();
        })
      Blank()
      this.footer()
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: 16, right: 16, bottom: 16 })
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.Bottom }) {
        AmbientBackground()
        Column() {
          Row({ space: 4 }) {
            BackButton(() => {
              this.back();
            })
            Text(longDay(Date.now()))
              .id('morningDate')
              .fontSize(12)
              .lineHeight(16)
              .fontColor($r('app.color.text_secondary'))
          }
          .width('100%')
          .height(48)
          .padding({ left: 4, right: 16 })

          this.greeting()

          if (this.lists().fromLastNight.length + this.lists().earlier.length === 0) {
            this.emptyMorning()
          } else {
            List({ space: 12 }) {
              if (this.lists().fromLastNight.length > 0) {
                ListItem() {
                  SectionHeading($r('app.string.morning_from_last_night'))
                }
              }
              ForEach(this.lists().fromLastNight, (item: Item) => {
                ListItem() {
                  this.card(item)
                }
              }, (item: Item) => this.cardKey(item))
              if (this.lists().earlier.length > 0) {
                ListItem() {
                  SectionHeading($r('app.string.morning_earlier'))
                }
              }
              ForEach(this.lists().earlier, (item: Item) => {
                ListItem() {
                  this.card(item)
                }
              }, (item: Item) => this.cardKey(item))
              ListItem() {
                this.footer()
              }
            }
            .id('morningList')
            .width('100%')
            .layoutWeight(1)
            .padding({ left: 16, right: 16 })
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
