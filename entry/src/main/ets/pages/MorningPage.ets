import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Capture } from '../model/Capture';
import { Item } from '../model/Item';
import { Settings } from '../data/Settings';
import { CalendarService } from '../services/CalendarService';
import { ItemRow, ItemRowActions } from '../components/ItemRow';
import { itemAsSuggestion, itemSource, MorningLists, planCount } from '../components/ItemFormat';
import { previewMarkDone, previewMorningLists, previewPlansByGroup, previewRemindLater } from '../components/PreviewItems';
import { PLANS_ROUTE, SETUP_ROUTE } from './Routes';

const TAG: string = 'MorningPage';
/** How long the title must be held to open the demo setup. */
const SETUP_PRESS_MS: number = 1500;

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

  @State running: boolean = false;
  /** Id of the row whose calendar request is in flight; empty when none. */
  @State busyId: string = '';
  @State rowNoteId: string = '';
  @State rowNote: ResourceStr = '';
  @State notice: ResourceStr = '';
  @State noticeIsError: boolean = false;

  private settings: Settings | undefined = undefined;
  private readonly calendar: CalendarService = new CalendarService();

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
    return previewMorningLists(this.items);
  }

  /** Redraws after an item changed. TODO(T-206): save through ItemStore here. */
  private changed(): void {
    this.items = this.items.slice();
  }

  private done(item: Item): void {
    if (previewMarkDone(this.items, item.id)) {
      this.changed();
      this.showInfo($r('app.string.item_done_notice', item.title));
    }
  }

  private remindLater(item: Item): void {
    if (previewRemindLater(this.items, item.id)) {
      this.changed();
      this.showInfo($r('app.string.item_later_task_notice', item.title));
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

  private runNight(): void {
    if (this.running) {
      return;
    }
    const key: string = this.settings !== undefined ? this.settings.getOpenAiApiKey() : '';
    if (key.length === 0) {
      this.showError($r('app.string.digest_not_set_up'));
      return;
    }
    // TODO(T-207, T-108): call NightService with the OpenAI night ranker.
    this.showInfo($r('app.string.morning_run_not_connected'));
  }

  private openSetup(): void {
    if (this.pages !== undefined && !this.running) {
      this.pages.pushPathByName(SETUP_ROUTE, null);
    }
  }

  /** Changes whenever a row's look changes, so ForEach rebuilds that row. */
  private rowKey(item: Item): string {
    const note: string = this.rowNoteId === item.id ? JSON.stringify(this.rowNote) : '';
    return `${item.id}|${item.status}|${item.snoozed}|${item.adjust}|${this.busyId !== ''}|${note}`;
  }

  @Builder
  row(item: Item) {
    ItemRow(item, itemSource(item, this.captures), this.busyId !== '' || this.running,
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

      Button($r('app.string.morning_open_plans', planCount(previewPlansByGroup(this.items))))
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
