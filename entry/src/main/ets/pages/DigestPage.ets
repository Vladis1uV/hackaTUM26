import { common } from '@kit.AbilityKit';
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

  /** Newest first: what the night run produced, plus what was handled during this visit. */
  private digestItems(): Capture[] {
    return this.captures
      .filter((c: Capture) => c.status === 'digested' || c.status === 'failed' || this.handledIds.includes(c.id))
      .reverse();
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
    const key: string = this.settings !== undefined ? this.settings.getApiKey() : '';
    if (key.length === 0) {
      this.showError($r('app.string.digest_need_key'));
      return;
    }
    const pending: number = this.digest.pending(this.captures).length;
    if (pending === 0) {
      this.showInfo($r('app.string.digest_nothing_new'));
      return;
    }
    this.running = true;
    this.runDone = 0;
    this.runTotal = pending;
    this.notice = '';
    this.notifyNotice = '';
    this.showNotificationSettings = false;
    try {
      // Asked before the run, while the user is looking at the screen, not when the run ends.
      await this.askForNotificationsOnce();
      let saveError: string = '';
      const report: DigestReport = await this.digest.run(this.captures, key, new Date(), (capture: Capture) => {
        this.runDone++;
        const error: string = this.persist();
        if (error.length > 0) {
          saveError = error;
        }
        hilog.info(0x0001, TAG, 'digested %{public}s: %{public}s', capture.id, capture.status);
      });
      if (saveError.length > 0) {
        this.showError(saveError);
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
    return `${capture.id}|${capture.status}|${capture.error ?? ''}|${busy}|${error}`;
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

  build() {
    NavDestination() {
      Column({ space: 12 }) {
        this.keySection()

        Button($r('app.string.digest_run'))
          .id('runNight')
          .width('100%')
          .enabled(this.hasKey && !this.running && this.busyId === '')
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

        if (this.digestItems().length === 0) {
          Text($r('app.string.digest_empty'))
            .fontSize(14)
            .fontColor($r('app.color.secondary_text'))
            .width('100%')
        } else {
          List({ space: 8 }) {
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
          }
          .id('digestList')
          .layoutWeight(1)
          .width('100%')
        }
      }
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
