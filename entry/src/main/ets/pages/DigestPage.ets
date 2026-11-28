import { common } from '@kit.AbilityKit';
import { LengthMetrics } from '@kit.ArkUI';
import { notificationManager } from '@kit.NotificationKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Capture } from '../model/Capture';
import { CaptureStore } from '../data/CaptureStore';
import { Settings } from '../data/Settings';
import { ClaudeExtractor } from '../services/ClaudeExtractor';
import { DigestReport, DigestService } from '../services/DigestService';
import { CalendarService } from '../services/CalendarService';
import { DigestNotifier } from '../services/actions/DigestNotifier';
import { DigestNotifyResult } from '../services/actions/DigestNotice';
import { DigestRow, DigestRowActions } from '../components/DigestRow';
import { canAddToCalendar, maskedKey } from '../components/DigestFormat';
import { CaptureRow } from '../components/CaptureRow';
import { demoHistoryItems, inDemoMode, offeredSimulated } from '../components/DemoLabels';
import { withDemoHistory, withoutDemoData } from '../data/DemoHistory';
import { withSimulatedCaptures } from '../services/actions/SimulatedContacts';
import { applyRarity, unusualFirst } from '../services/actions/Rarity';

const TAG: string = 'DigestPage';

/** The notification dialog is offered once per app session; after that the screen points to Settings. */
let askedForNotifications: boolean = false;

function errorMessage(e: Object): string {
  const message: string | undefined = (e as Error).message;
  return message !== undefined && message.length > 0 ? message : JSON.stringify(e);
}

/**
 * Morning digest: the API key, the simulated night run, and the suggestions it produced,
 * each of which can be added to the calendar or dismissed.
 */
@Component
export struct DigestPage {
  /** The inbox shared with the Today screen. Reassigned after every change so rows redraw. */
  @Consume('inbox') captures: Capture[];
  store: CaptureStore | undefined = undefined;

  @State hasKey: boolean = false;
  @State keyHint: string = '';
  @State editingKey: boolean = false;
  @State keyInput: string = '';

  @State running: boolean = false;
  @State runDone: number = 0;
  @State runTotal: number = 0;
  /** Id of the row whose calendar or retry request is in flight; empty when none. */
  @State busyId: string = '';
  @State rowErrorId: string = '';
  @State rowErrorText: string = '';

  @State notice: ResourceStr = '';
  @State noticeIsError: boolean = false;
  @State notifyNotice: string = '';
  @State showNotificationSettings: boolean = false;

  /** Captures accepted or dismissed in this visit, kept on screen so the user sees the outcome. */
  @State handledIds: string[] = [];
  /** Whether the mock user's history is listed under the digest. */
  @State showHistory: boolean = false;

  private settings: Settings | undefined = undefined;
  private readonly digest: DigestService = new DigestService(new ClaudeExtractor());
  private readonly calendar: CalendarService = new CalendarService();
  private readonly notifier: DigestNotifier = new DigestNotifier();

  aboutToAppear(): void {
    const context: Context | undefined = this.getUIContext().getHostContext();
    if (context === undefined) {
      this.showError($r('app.string.notice_storage_unavailable'));
      return;
    }
    try {
      this.settings = new Settings(context);
      this.refreshKey();
    } catch (e) {
      hilog.error(0x0001, TAG, 'settings unavailable: %{public}s', JSON.stringify(e));
      this.showError(errorMessage(e as Object));
    }
  }

  private uiAbilityContext(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  private refreshKey(): void {
    const key: string = this.settings !== undefined ? this.settings.getApiKey() : '';
    this.hasKey = key.length > 0;
    this.keyHint = this.hasKey ? maskedKey(key) : '';
    this.editingKey = !this.hasKey;
  }

  private async saveKey(): Promise<void> {
    if (this.settings === undefined) {
      return;
    }
    const value: string = this.keyInput.trim();
    if (value.length === 0) {
      return;
    }
    try {
      await this.settings.setApiKey(value);
      this.keyInput = '';
      this.refreshKey();
      this.showInfo($r('app.string.digest_key_saved'));
    } catch (e) {
      hilog.error(0x0001, TAG, 'saving the key failed: %{public}s', JSON.stringify(e));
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

  /** Writes the inbox and redraws. Returns the error message when the write failed, else ''. */
  private persist(): string {
    this.captures = this.captures.slice();
    if (this.store === undefined) {
      return 'The inbox could not be opened, so the result was not stored.';
    }
    try {
      this.store.save(this.captures);
      return '';
    } catch (e) {
      hilog.error(0x0001, TAG, 'save failed: %{public}s', JSON.stringify(e));
      return errorMessage(e as Object);
    }
  }

  /**
   * What the night run produced, plus what was handled during this visit: the most unusual
   * first, then newer before older.
   */
  private digestItems(): Capture[] {
    return unusualFirst(this.captures
      .filter((c: Capture) => c.status === 'digested' || c.status === 'failed' || this.handledIds.includes(c.id)));
  }

  /** Scores every digested capture against the history before it, and stores the result. */
  private rescore(): string {
    applyRarity(this.captures);
    return this.persist();
  }

  private loadDemo(): void {
    if (this.running || this.busyId !== '') {
      return;
    }
    this.captures = withDemoHistory(this.captures, Date.now());
    const error: string = this.rescore();
    if (error.length > 0) {
      this.showError(error);
    } else {
      this.showInfo($r('app.string.demo_loaded'));
    }
  }

  /** Removes the mock user's history and the simulated calls and messages; real captures stay. */
  private removeDemo(): void {
    if (this.running || this.busyId !== '') {
      return;
    }
    this.captures = withoutDemoData(this.captures);
    this.showHistory = false;
    this.handledIds = this.handledIds.filter((id: string) => this.captures.some((c: Capture) => c.id === id));
    const error: string = this.rescore();
    if (error.length > 0) {
      this.showError(error);
    } else {
      this.showInfo($r('app.string.demo_removed'));
    }
  }

  private async askForNotificationsOnce(): Promise<void> {
    if (askedForNotifications) {
      return;
    }
    askedForNotifications = true;
    await this.notifier.requestPermission(this.uiAbilityContext());
  }

  private async runNight(): Promise<void> {
    // The lock is taken before the first await: a second tap while the permission dialog
    // is open must not start a second run over the same captures.
    if (this.running || this.busyId !== '') {
      return;
    }
    const demo: boolean = inDemoMode(this.captures);
    const key: string = this.settings !== undefined ? this.settings.getApiKey() : '';
    const pending: number = this.digest.pending(this.captures).length;
    if (pending === 0 && !demo) {
      this.showInfo($r('app.string.digest_nothing_new'));
      return;
    }
    // Simulated calls and messages arrive already understood, so they need no key; only
    // real captures go to the model. In demo mode the run goes ahead without a key and
    // leaves the real captures waiting.
    if (pending > 0 && key.length === 0 && !demo) {
      this.showError($r('app.string.digest_need_key'));
      return;
    }
    const toModel: number = key.length > 0 ? pending : 0;
    this.running = true;
    this.runDone = 0;
    this.runTotal = toModel;
    this.notice = '';
    this.notifyNotice = '';
    this.showNotificationSettings = false;
    try {
      // Asked before the run, while the user is looking at the screen, not when the run ends.
      await this.askForNotificationsOnce();
      let saveError: string = '';
      if (demo) {
        // Simulation: in demo mode the night also brings today's missed calls and messages
        // from the simulated source, because an ordinary app cannot read the real ones.
        this.captures = withSimulatedCaptures(this.captures, Date.now());
        saveError = this.persist();
      }
      let report: DigestReport = { processed: 0, understood: 0, failed: 0 };
      if (toModel > 0) {
        report = await this.digest.run(this.captures, key, new Date(), (capture: Capture) => {
          this.runDone++;
          const error: string = this.persist();
          if (error.length > 0) {
            saveError = error;
          }
          hilog.info(0x0001, TAG, 'digested %{public}s: %{public}s', capture.id, capture.status);
        });
      }
      // Rarity is measured once everything of the night is understood.
      const scoreError: string = this.rescore();
      if (scoreError.length > 0) {
        saveError = scoreError;
      }
      if (saveError.length > 0) {
        this.showError(saveError);
      } else if (pending > 0 && toModel === 0) {
        // Only say the simulated source brought something when it did: items the user
        // already dismissed stay dismissed and are not offered again.
        this.showInfo(offeredSimulated(this.captures) > 0 ?
          $r('app.string.digest_run_waiting_for_key', pending) : $r('app.string.digest_waiting_for_key', pending));
      } else if (pending === 0) {
        this.showInfo(offeredSimulated(this.captures) > 0 ?
          $r('app.string.digest_run_simulated_only') : $r('app.string.digest_nothing_new'));
      } else if (report.failed === 0) {
        this.showInfo($r('app.string.digest_run_all', report.understood));
      } else {
        this.showInfo($r('app.string.digest_run_some', report.understood, report.failed));
      }
      await this.announce(report);
    } catch (e) {
      hilog.error(0x0001, TAG, 'night run failed: %{public}s', JSON.stringify(e));
      this.showError(errorMessage(e as Object));
    } finally {
      this.running = false;
    }
  }

  private async announce(report: DigestReport): Promise<void> {
    const context: Context | undefined = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    const result: DigestNotifyResult = await this.notifier.notify(context, report);
    hilog.info(0x0001, TAG, 'notify: %{public}s', result.status);
    if (result.status === 'notAllowed') {
      this.notifyNotice = result.message;
      this.showNotificationSettings = true;
    } else if (result.status === 'failed') {
      this.notifyNotice = result.message;
    }
  }

  private async openNotificationSettings(): Promise<void> {
    try {
      await notificationManager.openNotificationSettings(this.uiAbilityContext());
    } catch (e) {
      hilog.error(0x0001, TAG, 'could not open notification settings: %{public}s', JSON.stringify(e));
      this.notifyNotice = errorMessage(e as Object);
    }
  }

  private setRowError(capture: Capture, message: string): void {
    this.rowErrorId = message.length > 0 ? capture.id : '';
    this.rowErrorText = message;
  }

  private async accept(capture: Capture): Promise<void> {
    if (capture.suggestion === undefined || !canAddToCalendar(capture.suggestion) || this.busyId !== '') {
      return;
    }
    this.busyId = capture.id;
    this.setRowError(capture, '');
    try {
      const eventId: number = await this.calendar.addEvent(this.uiAbilityContext(), capture.suggestion);
      // The event exists now, so the capture stays 'added' even if storing that fails:
      // reverting would invite a second, duplicate event.
      capture.eventId = eventId;
      capture.status = 'added';
      this.handledIds = this.handledIds.concat([capture.id]);
      this.setRowError(capture, this.persist());
    } catch (e) {
      hilog.error(0x0001, TAG, 'adding the event failed: %{public}s', JSON.stringify(e));
      this.setRowError(capture, errorMessage(e as Object));
    } finally {
      this.busyId = '';
    }
  }

  private dismiss(capture: Capture): void {
    if (this.busyId !== '') {
      return;
    }
    capture.status = 'dismissed';
    this.handledIds = this.handledIds.concat([capture.id]);
    this.setRowError(capture, this.persist());
  }

  private async retry(capture: Capture): Promise<void> {
    const key: string = this.settings !== undefined ? this.settings.getApiKey() : '';
    if (key.length === 0) {
      this.showError($r('app.string.digest_need_key'));
      return;
    }
    if (this.busyId !== '' || this.running) {
      return;
    }
    this.busyId = capture.id;
    this.setRowError(capture, '');
    try {
      // The service never throws for a single item: a second failure lands in capture.error.
      await this.digest.run([capture], key, new Date(), () => {
      });
      applyRarity(this.captures);
      this.setRowError(capture, this.persist());
    } finally {
      this.busyId = '';
    }
  }

  /** Changes whenever a row's look changes, so ForEach rebuilds that row. */
  private rowKey(capture: Capture): string {
    // Every row's buttons are disabled while anything is in flight, so that state is part of every key.
    const busy: boolean = this.busyId !== '' || this.running;
    const error: string = this.rowErrorId === capture.id ? this.rowErrorText : '';
    const reason: string = capture.suggestion?.rarityReason ?? '';
    return `${capture.id}|${capture.status}|${capture.error ?? ''}|${busy}|${error}|${reason}`;
  }

  @Builder
  keySection() {
    Column({ space: 8 }) {
      Text($r('app.string.digest_key_label'))
        .fontSize(14)
        .fontColor($r('app.color.secondary_text'))
        .width('100%')
      if (this.editingKey) {
        TextInput({ text: this.keyInput, placeholder: $r('app.string.digest_key_placeholder') })
          .id('apiKeyInput')
          .type(InputType.Password)
          .onChange((value: string) => {
            this.keyInput = value;
          })
        Row({ space: 8 }) {
          Button($r('app.string.digest_key_save'))
            .id('apiKeySave')
            .enabled(this.keyInput.trim().length > 0)
            .onClick(() => {
              this.saveKey();
            })
          if (this.hasKey) {
            Button($r('app.string.digest_key_cancel'))
              .backgroundColor($r('app.color.secondary_button'))
              .fontColor($r('app.color.primary_text'))
              .onClick(() => {
                this.keyInput = '';
                this.editingKey = false;
              })
          }
        }
      } else {
        Row({ space: 8 }) {
          Text(this.keyHint)
            .id('apiKeyHint')
            .fontSize(16)
            .fontColor($r('app.color.primary_text'))
            .layoutWeight(1)
          Button($r('app.string.digest_key_change'))
            .backgroundColor($r('app.color.secondary_button'))
            .fontColor($r('app.color.primary_text'))
            .enabled(!this.running)
            .onClick(() => {
              this.editingKey = true;
            })
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  demoSection() {
    Column({ space: 8 }) {
      if (inDemoMode(this.captures)) {
        Text($r('app.string.demo_on', demoHistoryItems(this.captures).length))
          .id('demoStatus')
          .fontSize(14)
          .fontColor($r('app.color.demo_label_text'))
          .width('100%')
        Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(8) } }) {
          Button(this.showHistory ? $r('app.string.demo_hide_history') : $r('app.string.demo_show_history'))
            .id('demoToggleHistory')
            .backgroundColor($r('app.color.secondary_button'))
            .fontColor($r('app.color.primary_text'))
            .onClick(() => {
              this.showHistory = !this.showHistory;
            })
          Button($r('app.string.demo_remove'))
            .id('demoRemove')
            .backgroundColor($r('app.color.secondary_button'))
            .fontColor($r('app.color.primary_text'))
            .enabled(!this.running && this.busyId === '')
            .onClick(() => {
              this.removeDemo();
            })
        }
      } else {
        Text($r('app.string.demo_off'))
          .fontSize(13)
          .fontColor($r('app.color.secondary_text'))
          .width('100%')
        Button($r('app.string.demo_load'))
          .id('demoLoad')
          .backgroundColor($r('app.color.secondary_button'))
          .fontColor($r('app.color.primary_text'))
          .enabled(!this.running && this.busyId === '')
          .onClick(() => {
            this.loadDemo();
          })
      }
    }
    .width('100%')
  }

  @Builder
  controls() {
    Column({ space: 12 }) {
      this.keySection()
      this.demoSection()

      Button($r('app.string.digest_run'))
        .id('runNight')
        .width('100%')
        .enabled((this.hasKey || inDemoMode(this.captures)) && !this.running && this.busyId === '')
        .onClick(() => {
          this.runNight();
        })
      Text($r('app.string.digest_run_simulation_note'))
        .fontSize(12)
        .fontColor($r('app.color.secondary_text'))
        .width('100%')

      if (this.running) {
        Row({ space: 8 }) {
          LoadingProgress()
            .width(24)
            .height(24)
          Text($r('app.string.digest_progress', this.runDone, this.runTotal))
            .id('runProgress')
            .fontSize(14)
            .fontColor($r('app.color.secondary_text'))
        }
        .width('100%')
      }

      if (this.notice !== '') {
        Text(this.notice)
          .id('digestNotice')
          .fontSize(14)
          .fontColor(this.noticeIsError ? $r('app.color.error_text') : $r('app.color.secondary_text'))
          .width('100%')
      }

      if (this.notifyNotice.length > 0) {
        Text(this.notifyNotice)
          .id('notifyNotice')
          .fontSize(14)
          .fontColor($r('app.color.secondary_text'))
          .width('100%')
        if (this.showNotificationSettings) {
          Button($r('app.string.digest_open_notification_settings'))
            .backgroundColor($r('app.color.secondary_button'))
            .fontColor($r('app.color.primary_text'))
            .onClick(() => {
              this.openNotificationSettings();
            })
        }
      }
    }
    .width('100%')
  }

  build() {
    NavDestination() {
      // One scrolling list for the whole page, so the suggestions get the screen, not a window under the controls.
      List({ space: 12 }) {
        ListItem() {
          this.controls()
        }
        if (this.digestItems().length === 0) {
          ListItem() {
            Text($r('app.string.digest_empty'))
              .fontSize(14)
              .fontColor($r('app.color.secondary_text'))
              .width('100%')
          }
        }
        ForEach(this.digestItems(), (capture: Capture) => {
          ListItem() {
            DigestRow(capture, this.busyId !== '' || this.running,
              this.rowErrorId === capture.id ? this.rowErrorText : '', {
                onAccept: () => {
                  this.accept(capture);
                },
                onDismiss: () => {
                  this.dismiss(capture);
                },
                onRetry: () => {
                  this.retry(capture);
                }
              } as DigestRowActions)
          }
        }, (capture: Capture) => this.rowKey(capture))

        if (this.showHistory) {
          ListItem() {
            Text($r('app.string.demo_history_title'))
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.primary_text'))
              .width('100%')
              .margin({ top: 8 })
          }
          ForEach(demoHistoryItems(this.captures), (capture: Capture) => {
            ListItem() {
              CaptureRow(capture)
            }
          }, (capture: Capture) => capture.id)
        }
      }
      .id('digestList')
      .width('100%')
      .height('100%')
      .padding(16)
    }
    .title($r('app.string.digest_title'))
    .backgroundColor($r('app.color.page_background'))
    // Leaving mid-run would let the run keep writing to a page that is gone.
    .onBackPressed(() => this.running || this.busyId !== '')
  }
}
