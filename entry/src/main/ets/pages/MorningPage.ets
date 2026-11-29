import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Capture } from '../model/Capture';
import { Item } from '../model/Item';
import { Settings } from '../data/Settings';
import { CalendarService } from '../services/CalendarService';
import { ItemRow, ItemRowActions } from '../components/ItemRow';
import { itemAsSuggestion, itemRecognitionSimulated, itemSource, planCount } from '../components/ItemFormat';
import { withDemoItems, withoutDemoItems } from '../data/DemoItems';
import { withoutDemoData } from '../data/DemoHistory';
import { DigestReport } from '../services/DigestService';
import { DigestNotifier } from '../services/actions/DigestNotifier';
import { DigestNotifyResult } from '../services/actions/DigestNotice';
import { NightOutcome, NightService } from '../services/actions/NightService';
import { markDone, MorningLists, morningLists, plansByGroup, remindLater } from '../services/actions/Ranking';
import { OpenAiNightRanker } from '../services/understanding/OpenAiNightRanker';
import { AppStores } from './AppStores';
import { PLANS_ROUTE, SETUP_ROUTE } from './Routes';

const TAG: string = 'MorningPage';
/** How long the title must be held to open the demo setup. */
const SETUP_PRESS_MS: number = 1500;
/** The notification permission is asked for once per app start, before the first night run. */
let askedForNotifications: boolean = false;

function errorMessage(e: Object): string {
  const message: string | undefined = (e as Error).message;
  return message !== undefined && message.length > 0 ? message : JSON.stringify(e);
}

/**
 * The morning: the night run (a simulation of the overnight run) and the tasks that matter,
 * in two lists, "From last night" and "Earlier". Plans are one tap away. Holding the title
 * opens the hidden demo setup.
 */
@Component
export struct MorningPage {
  /** All tasks and plans, shared with the Plans screen. Reassigned after every change so rows redraw. */
  @Consume('items') items: Item[];
  /** The inbox, only to show where an item came from. */
  @Consume('inbox') captures: Capture[];
  /** The app's navigation stack, for the Plans screen and the demo setup. */
  pages: NavPathStack | undefined = undefined;
  /** The stores of the Today page; every change is saved at once. */
  stores: AppStores | undefined = undefined;

  @State running: boolean = false;
  /** Id of the row whose calendar request is in flight; empty when none. */
  @State busyId: string = '';
  @State rowNoteId: string = '';
  @State rowNote: ResourceStr = '';
  @State notice: ResourceStr = '';
  @State noticeIsError: boolean = false;
  /** What the notification step said after a run, when it could not notify. */
  @State notifyNotice: string = '';

  private settings: Settings | undefined = undefined;
  private readonly calendar: CalendarService = new CalendarService();
  private readonly notifier: DigestNotifier = new DigestNotifier();

  aboutToAppear(): void {
    const context: Context | undefined = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      this.settings = new Settings(context);
    } catch (e) {
      hilog.error(0x0001, TAG, 'settings unavailable: %{public}s', JSON.stringify(e));
      this.showError(errorMessage(e as Object));
    }
  }

  private showInfo(message: ResourceStr): void {
    this.notice = message;
    this.noticeIsError = false;
  }

  private showError(message: ResourceStr): void {
    this.notice = message;
    this.noticeIsError = true;
  }

  private lists(): MorningLists {
    return morningLists(this.items);
  }

  private uiAbilityContext(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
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
      this.showError(errorMessage(e as Object));
      return false;
    }
  }

  private done(item: Item): void {
    if (markDone(this.items, item.id) && this.changed()) {
      this.showInfo($r('app.string.item_done_notice', item.title));
    }
  }

  private remindLater(item: Item): void {
    if (remindLater(this.items, item.id) && this.changed()) {
      this.showInfo($r('app.string.item_later_task_notice', item.title));
    }
  }

  private hasDemoItems(): boolean {
    return this.items.some((item: Item) => item.demo === true);
  }

  /** Loads the mock user's tasks and plans, or removes all demo data (items and captures). */
  private toggleDemo(): void {
    if (this.stores === undefined || this.running) {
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
      this.showError(errorMessage(e as Object));
      return;
    }
    this.items = items;
    this.captures = captures;
    this.showInfo(removing ? $r('app.string.demo_removed') : $r('app.string.morning_demo_loaded'));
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

  private async askForNotificationsOnce(): Promise<void> {
    if (askedForNotifications) {
      return;
    }
    askedForNotifications = true;
    await this.notifier.requestPermission(this.uiAbilityContext());
  }

  /** The simulated overnight run: one call to the night service, which ranks and saves. */
  private async runNight(): Promise<void> {
    // The lock is taken before the first await, so a second tap cannot start a second run.
    if (this.running || this.busyId !== '') {
      return;
    }
    // Without the model key the demo is not set up: the run does not start, and the page
    // names the setup screen instead of asking for a key here.
    const key: string = this.settings !== undefined ? this.settings.getOpenAiApiKey() : '';
    if (key.length === 0) {
      this.showError($r('app.string.digest_not_set_up'));
      return;
    }
    if (this.stores === undefined) {
      this.showError($r('app.string.notice_storage_unavailable'));
      return;
    }
    this.running = true;
    this.notice = '';
    this.notifyNotice = '';
    try {
      await this.askForNotificationsOnce();
      const context: Context = this.uiAbilityContext();
      const service: NightService = new NightService(new OpenAiNightRanker(), this.stores,
        (report: DigestReport): Promise<DigestNotifyResult> => this.notifier.notify(context, report));
      const outcome: NightOutcome = await service.run(this.captures, this.items, key, Date.now());
      this.captures = outcome.captures;
      this.items = outcome.items;
      hilog.info(0x0001, TAG, 'night run ok=%{public}s sent=%{public}d tasks=%{public}d plans=%{public}d saved=%{public}s',
        String(outcome.ok), outcome.sent, outcome.addedTasks, outcome.addedPlans, String(outcome.saved));
      if (!outcome.ok || !outcome.saved) {
        this.showError(outcome.message);
      } else if (outcome.sent === 0) {
        this.showInfo($r('app.string.morning_run_nothing'));
      } else {
        this.showInfo($r('app.string.morning_run_done', outcome.addedTasks, outcome.addedPlans));
      }
      const notice: DigestNotifyResult | undefined = outcome.notice;
      if (notice !== undefined && (notice.status === 'notAllowed' || notice.status === 'failed')) {
        this.notifyNotice = notice.message;
      }
    } finally {
      this.running = false;
    }
  }

  private openSetup(): void {
    if (this.pages !== undefined && !this.running) {
      this.pages.pushPathByName(SETUP_ROUTE, null);
    }
  }

  /** Changes whenever a row's look changes, so ForEach rebuilds that row. */
  private rowKey(item: Item): string {
    const note: string = this.rowNoteId === item.id ? JSON.stringify(this.rowNote) : '';
    return `${item.id}|${item.status}|${item.snoozed}|${item.adjust}|${item.importance}|${this.busyId !== ''}|` +
      `${this.running}|${itemRecognitionSimulated(item, this.captures)}|${note}`;
  }

  @Builder
  row(item: Item) {
    ItemRow(item, itemSource(item, this.captures), itemRecognitionSimulated(item, this.captures),
      this.busyId !== '' || this.running,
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

  @Builder
  listTitle(title: Resource, count: number) {
    Column({ space: 4 }) {
      Text(title)
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.primary_text'))
        .width('100%')
        .margin({ top: 8 })
      if (count === 0) {
        Text($r('app.string.morning_list_empty'))
          .fontSize(14)
          .fontColor($r('app.color.secondary_text'))
          .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  controls() {
    Column({ space: 12 }) {
      Text($r('app.string.morning_profile_label'))
        .id('profileLabel')
        .fontSize(13)
        .fontColor($r('app.color.demo_label_text'))
        .backgroundColor($r('app.color.demo_label_background'))
        .borderRadius(8)
        .padding(8)
        .width('100%')

      Button($r('app.string.digest_run'))
        .id('runNight')
        .width('100%')
        .enabled(!this.running && this.busyId === '')
        .onClick(() => {
          this.runNight();
        })
      Text($r('app.string.digest_run_simulation_note'))
        .fontSize(12)
        .fontColor($r('app.color.secondary_text'))
        .width('100%')
      Text($r('app.string.morning_model_note'))
        .id('modelNote')
        .fontSize(12)
        .fontColor($r('app.color.secondary_text'))
        .width('100%')

      if (this.running) {
        LoadingProgress()
          .width(24)
          .height(24)
      }
      if (this.notice !== '') {
        Text(this.notice)
          .id('morningNotice')
          .fontSize(14)
          .fontColor(this.noticeIsError ? $r('app.color.error_text') : $r('app.color.secondary_text'))
          .width('100%')
      }
      if (this.notifyNotice.length > 0) {
        Text(this.notifyNotice)
          .id('notifyNotice')
          .fontSize(13)
          .fontColor($r('app.color.secondary_text'))
          .width('100%')
      }

      Button(this.hasDemoItems() ? $r('app.string.demo_remove') : $r('app.string.morning_demo_load'))
        .id('demoToggle')
        .width('100%')
        .backgroundColor($r('app.color.secondary_button'))
        .fontColor($r('app.color.primary_text'))
        .enabled(!this.running && this.busyId === '')
        .onClick(() => {
          this.toggleDemo();
        })

      Button($r('app.string.morning_open_plans', planCount(plansByGroup(this.items))))
        .id('openPlans')
        .width('100%')
        .backgroundColor($r('app.color.secondary_button'))
        .fontColor($r('app.color.primary_text'))
        .onClick(() => {
          if (this.pages !== undefined) {
            this.pages.pushPathByName(PLANS_ROUTE, null);
          }
        })
    }
    .width('100%')
  }

  /** The page title; holding it opens the hidden demo setup. */
  @Builder
  titleBar() {
    Text($r('app.string.morning_title'))
      .id('morningTitle')
      .fontSize(24)
      .fontWeight(FontWeight.Bold)
      .fontColor($r('app.color.primary_text'))
      .height('100%')
      .gesture(LongPressGesture({ duration: SETUP_PRESS_MS }).onAction(() => {
        this.openSetup();
      }))
  }

  build() {
    NavDestination() {
      List({ space: 8 }) {
        ListItem() {
          this.controls()
        }
        ListItem() {
          this.listTitle($r('app.string.morning_from_last_night'), this.lists().fromLastNight.length)
        }
        ForEach(this.lists().fromLastNight, (item: Item) => {
          ListItem() {
            this.row(item)
          }
        }, (item: Item) => this.rowKey(item))
        ListItem() {
          this.listTitle($r('app.string.morning_earlier'), this.lists().earlier.length)
        }
        ForEach(this.lists().earlier, (item: Item) => {
          ListItem() {
            this.row(item)
          }
        }, (item: Item) => this.rowKey(item))
      }
      .id('morningList')
      .width('100%')
      .height('100%')
      .padding(16)
    }
    .title(this.titleBar)
    .backgroundColor($r('app.color.page_background'))
    .onBackPressed(() => this.running || this.busyId !== '')
  }
}
