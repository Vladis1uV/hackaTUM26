import { AmbientBackground } from '../components/Ambient';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Settings } from '../data/Settings';
import { HistoryStore } from '../data/HistoryStore';
import { demoMonth, withDemoMonth } from '../data/DemoMonth';
import { withoutDemoMonth } from '../data/HistoryRules';
import { HistoryText } from '../model/History';
import { Capture } from '../model/Capture';
import { CaptureStore } from '../data/CaptureStore';
import { picker } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { GalleryIngest, IngestResult } from '../services/actions/GalleryIngest';
import { StoreSink } from '../services/actions/StoreSink';
import { chooseRecognizer } from '../services/understanding/OpenAiVisionRecognizer';
import { common } from '@kit.AbilityKit';
import { CallLog } from '../services/actions/CallLog';
import { copyDownloadsToGallery } from '../services/actions/GalleryImport';
import { catchUpGallery, forgetSeenImages } from '../services/actions/GalleryWatcher';
import { NightRun, NightRunResult } from '../services/actions/NightRun';
import { SuggestionStore } from '../data/SuggestionStore';
import { updateWidgets } from '../widget/WidgetUpdater';
import { cleanApiKey, maskedKey } from '../components/KeyFormat';
import { ScreenHeader } from '../components/Parts';

const TAG: string = 'DemoSetupPage';

function errorMessage(e: Object): string {
  const message: string | undefined = (e as Error).message;
  return message !== undefined && message.length > 0 ? message : JSON.stringify(e);
}

/**
 * Demo setup: the one place where the key for the simulated system model is entered. It is
 * reached only by a long press on the Home title or the morning greeting, so it is not part of the normal flow.
 * The key is stored with `Settings.setOpenAiApiKey` and never shown in full after saving.
 */
@Component
export struct DemoSetupPage {
  /** The app's navigation stack. */
  pages: NavPathStack | undefined = undefined;
  /** The Home list's inbox, reloaded after a night run so the new labels show at once. */
  @Consume('inbox') captures: Capture[];
  @State hasKey: boolean = false;
  @State keyHint: string = '';
  @State editing: boolean = false;
  @State keyInput: string = '';
  @State notice: ResourceStr = '';
  @State noticeIsError: boolean = false;

  /** How many demo texts are stored; 0 when the demo month is not loaded. */
  @State demoTexts: number = 0;

  private settings: Settings | undefined = undefined;
  private history: HistoryStore | undefined = undefined;
  /** True while demo calls are written or removed. */
  @State callsBusy: boolean = false;
  /** True while the night run is under way. */
  @State nightBusy: boolean = false;

  aboutToAppear(): void {
    const context: Context | undefined = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    this.history = new HistoryStore(context.filesDir);
    this.demoTexts = this.history.load().filter((entry: HistoryText) => entry.demo).length;
    try {
      this.settings = new Settings(context);
      this.refresh();
    } catch (e) {
      hilog.error(0x0001, TAG, 'settings unavailable: %{public}s', JSON.stringify(e));
      this.notice = errorMessage(e as Object);
      this.noticeIsError = true;
    }
  }

  private refresh(): void {
    const key: string = this.settings !== undefined ? this.settings.getOpenAiApiKey() : '';
    this.hasKey = key.length > 0;
    this.keyHint = this.hasKey ? maskedKey(key) : '';
    this.editing = !this.hasKey;
  }

  private async save(): Promise<void> {
    if (this.settings === undefined || this.keyInput.trim().length === 0) {
      return;
    }
    // A pasted key can pick up spaces or letters changed by the keyboard; OpenAI then rejects
    // it with a bare "400 Bad Request". Clean what is safe to clean and refuse the rest.
    const value: string = cleanApiKey(this.keyInput);
    if (value.length === 0) {
      this.notice = $r('app.string.setup_key_invalid');
      this.noticeIsError = true;
      return;
    }
    try {
      await this.settings.setOpenAiApiKey(value);
      this.keyInput = '';
      this.refresh();
      this.notice = $r('app.string.setup_key_saved');
      this.noticeIsError = false;
    } catch (e) {
      hilog.error(0x0001, TAG, 'saving the key failed: %{public}s', JSON.stringify(e));
      this.notice = errorMessage(e as Object);
      this.noticeIsError = true;
    }
  }

  /** Loads the mock month into the history, or removes it; only demo entries are touched. */
  private changeDemoMonth(load: boolean): void {
    if (this.history === undefined) {
      return;
    }
    const now: number = Date.now();
    const stored: HistoryText[] = this.history.load();
    const next: HistoryText[] = load ? withDemoMonth(stored, now) : withoutDemoMonth(stored);
    try {
      this.history.save(next, now);
    } catch (e) {
      hilog.error(0x0001, TAG, 'saving the history failed: %{public}s', JSON.stringify(e));
      this.notice = errorMessage(e as Object);
      this.noticeIsError = true;
      return;
    }
    const before: number = this.demoTexts;
    this.demoTexts = next.filter((entry: HistoryText) => entry.demo).length;
    this.notice = load ? $r('app.string.setup_demo_month_loaded', demoMonth(now).length) :
      $r('app.string.setup_demo_month_removed', before);
    this.noticeIsError = false;
  }

  /** Writes the demo month of calls into the system call log, or removes exactly those rows. */
  private async changeDemoCalls(add: boolean): Promise<void> {
    if (this.callsBusy) {
      return;
    }
    this.callsBusy = true;
    try {
      const log: CallLog = new CallLog(this.getUIContext().getHostContext() as common.UIAbilityContext);
      const rows: number = add ? await log.seedDemo() : await log.removeDemo();
      this.notice = add ? $r('app.string.setup_demo_calls_added', rows) : $r('app.string.setup_demo_calls_removed', rows);
      AppStorage.setOrCreate<number>('callsChanged', Date.now());
      this.noticeIsError = false;
    } catch (e) {
      hilog.error(0x0001, TAG, 'demo calls failed: %{public}s', JSON.stringify(e));
      this.notice = errorMessage(e as Object);
      this.noticeIsError = true;
    } finally {
      this.callsBusy = false;
    }
  }

  /** The simulated night: one run now instead of overnight (T-603; T-605 adds the scheduled one). */
  private async runNight(): Promise<void> {
    if (this.nightBusy) {
      return;
    }
    this.nightBusy = true;
    this.notice = $r('app.string.setup_night_running');
    this.noticeIsError = false;
    const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const result: NightRunResult = await new NightRun().run(context);
    this.nightBusy = false;
    this.captures = new CaptureStore(context.filesDir).load();
    if (!result.ok) {
      this.notice = result.message;
      this.noticeIsError = true;
    } else if (result.sentCaptures + result.sentCalls === 0) {
      this.notice = $r('app.string.setup_night_nothing');
    } else {
      this.notice = $r('app.string.setup_night_done', result.sentCaptures, result.sentCalls, result.added);
    }
  }

  /** Starts the demo over: no suggestions, nothing marked as sent; the saved images stay. */
  private async resetNight(): Promise<void> {
    const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      new SuggestionStore(context.filesDir).reset();
      await updateWidgets(context);
      this.notice = $r('app.string.setup_night_reset_done');
      this.noticeIsError = false;
    } catch (e) {
      hilog.error(0x0001, TAG, 'reset failed: %{public}s', JSON.stringify(e));
      this.notice = errorMessage(e as Object);
      this.noticeIsError = true;
    }
  }

  /** Demo: empties the list of saved images (the gallery itself is not touched). */
  private clearList(): void {
    const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      new CaptureStore(context.filesDir).save([]);
      this.captures = [];
      this.notice = $r('app.string.setup_list_cleared');
      this.noticeIsError = false;
    } catch (e) {
      this.notice = errorMessage(e as Object);
      this.noticeIsError = true;
    }
  }

  /** Demo: reads every image in the gallery again; images already in the list are skipped. */
  private async readWholeGallery(): Promise<void> {
    if (this.nightBusy) {
      return;
    }
    const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.nightBusy = true;
    this.notice = $r('app.string.setup_gallery_reading');
    this.noticeIsError = false;
    try {
      const store: CaptureStore = new CaptureStore(context.filesDir);
      forgetSeenImages(context);
      const key: string = this.settings !== undefined ? this.settings.getOpenAiApiKey() : '';
      const result: IngestResult | undefined = await catchUpGallery(context, new GalleryIngest(() => chooseRecognizer(key),
        new StoreSink(store), () => util.generateRandomUUID(), () => Date.now()));
      this.captures = store.load();
      this.notice = $r('app.string.setup_gallery_read', result !== undefined ? result.added : 0);
    } catch (e) {
      this.notice = errorMessage(e as Object);
      this.noticeIsError = true;
    } finally {
      this.nightBusy = false;
    }
  }

  /** Copies the images in Downloads into the gallery; the watcher then adds them to the list. */
  private async copyToGallery(): Promise<void> {
    if (this.nightBusy) {
      return;
    }
    this.nightBusy = true;
    try {
      const copied: number =
        await copyDownloadsToGallery(this.getUIContext().getHostContext() as common.UIAbilityContext);
      this.notice = $r('app.string.setup_gallery_copied', copied);
      this.noticeIsError = false;
    } catch (e) {
      this.notice = errorMessage(e as Object);
      this.noticeIsError = true;
    } finally {
      this.nightBusy = false;
    }
  }

  /**
   * Demo: picks image files (for example the team's samples in Downloads) and adds each as one of
   * today's captures, its text read by the cloud model like a new gallery image.
   */
  private async importImages(): Promise<void> {
    if (this.nightBusy) {
      return;
    }
    const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      const options: picker.DocumentSelectOptions = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 20;
      options.fileSuffixFilters = ['.jpg', '.jpeg', '.png'];
      const uris: string[] = await new picker.DocumentViewPicker(context).select(options);
      if (uris.length === 0) {
        return;
      }
      this.nightBusy = true;
      this.notice = $r('app.string.setup_import_reading', uris.length);
      this.noticeIsError = false;
      const key: string = this.settings !== undefined ? this.settings.getOpenAiApiKey() : '';
      const ingest: GalleryIngest = new GalleryIngest(() => chooseRecognizer(key),
        new StoreSink(new CaptureStore(context.filesDir)), () => util.generateRandomUUID(), () => Date.now());
      const result: IngestResult = await ingest.ingest(uris);
      this.captures = new CaptureStore(context.filesDir).load();
      this.notice = $r('app.string.setup_import_done', result.added);
    } catch (e) {
      hilog.error(0x0001, TAG, 'import failed: %{public}s', JSON.stringify(e));
      this.notice = errorMessage(e as Object);
      this.noticeIsError = true;
    } finally {
      this.nightBusy = false;
    }
  }

  /** One missed call from the brother, now, for the night run to find. */
  private async addMissedCall(): Promise<void> {
    if (this.callsBusy) {
      return;
    }
    this.callsBusy = true;
    try {
      const log: CallLog = new CallLog(this.getUIContext().getHostContext() as common.UIAbilityContext);
      await log.addMissedCall();
      this.notice = $r('app.string.setup_missed_call_added');
      AppStorage.setOrCreate<number>('callsChanged', Date.now());
      this.noticeIsError = false;
    } catch (e) {
      hilog.error(0x0001, TAG, 'missed call failed: %{public}s', JSON.stringify(e));
      this.notice = errorMessage(e as Object);
      this.noticeIsError = true;
    } finally {
      this.callsBusy = false;
    }
  }

  @Builder
  demoButtons() {
    Column({ space: 8 }) {
      Button($r('app.string.setup_night_run'))
        .id('runNightNow')
        .width('100%')
        .fontColor($r('app.color.text_on_accent'))
        .backgroundColor($r('app.color.accent'))
        .enabled(!this.nightBusy)
        .onClick(() => {
          this.runNight();
        })
      Text($r('app.string.setup_demo_heading'))
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .width('100%')
      Row({ space: 8 }) {
        Button($r('app.string.setup_demo_month_load'))
          .id('loadDemoMonth')
          .fontColor($r('app.color.accent'))
          .backgroundColor($r('app.color.accent_soft'))
          .onClick(() => {
            this.changeDemoMonth(true);
          })
        Button($r('app.string.setup_demo_month_remove'))
          .id('removeDemoMonth')
          .fontColor($r('app.color.accent'))
          .backgroundColor($r('app.color.accent_soft'))
          .enabled(this.demoTexts > 0)
          .onClick(() => {
            this.changeDemoMonth(false);
          })
      }
      .width('100%')
      Row({ space: 8 }) {
        Button($r('app.string.setup_demo_calls_add'))
          .id('addDemoCalls')
          .fontColor($r('app.color.accent'))
          .backgroundColor($r('app.color.accent_soft'))
          .enabled(!this.callsBusy)
          .onClick(() => {
            this.changeDemoCalls(true);
          })
        Button($r('app.string.setup_demo_calls_remove'))
          .id('removeDemoCalls')
          .fontColor($r('app.color.accent'))
          .backgroundColor($r('app.color.accent_soft'))
          .enabled(!this.callsBusy)
          .onClick(() => {
            this.changeDemoCalls(false);
          })
      }
      .width('100%')
      Button($r('app.string.setup_list_clear'))
        .id('clearList')
        .width('100%')
        .fontColor($r('app.color.accent'))
        .backgroundColor($r('app.color.accent_soft'))
        .enabled(!this.nightBusy)
        .onClick(() => {
          this.clearList();
        })
      Button($r('app.string.setup_gallery_read_all'))
        .id('readWholeGallery')
        .width('100%')
        .fontColor($r('app.color.accent'))
        .backgroundColor($r('app.color.accent_soft'))
        .enabled(!this.nightBusy)
        .onClick(() => {
          this.readWholeGallery();
        })
      Button($r('app.string.setup_gallery_copy'))
        .id('copyToGallery')
        .width('100%')
        .fontColor($r('app.color.accent'))
        .backgroundColor($r('app.color.accent_soft'))
        .enabled(!this.nightBusy)
        .onClick(() => {
          this.copyToGallery();
        })
      Button($r('app.string.setup_import'))
        .id('importImages')
        .width('100%')
        .fontColor($r('app.color.accent'))
        .backgroundColor($r('app.color.accent_soft'))
        .enabled(!this.nightBusy)
        .onClick(() => {
          this.importImages();
        })
      Button($r('app.string.setup_night_reset'))
        .id('resetNight')
        .width('100%')
        .fontColor($r('app.color.accent'))
        .backgroundColor($r('app.color.accent_soft'))
        .enabled(!this.nightBusy)
        .onClick(() => {
          this.resetNight();
        })
      Button($r('app.string.setup_missed_call'))
        .id('addMissedCall')
        .width('100%')
        .fontColor($r('app.color.accent'))
        .backgroundColor($r('app.color.accent_soft'))
        .enabled(!this.callsBusy)
        .onClick(() => {
          this.addMissedCall();
        })
    }
    .width('100%')
    .margin({ top: 12 })
  }

  build() {
    NavDestination() {
      AmbientBackground()
      ScreenHeader($r('app.string.setup_title'), () => {
        if (this.pages !== undefined) {
          this.pages.pop();
        }
      })
      Column({ space: 12 }) {
        Text($r('app.string.setup_explanation'))
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')

        Text($r('app.string.setup_key_label'))
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')

        if (this.editing) {
          TextInput({ text: this.keyInput, placeholder: $r('app.string.setup_key_placeholder') })
            .id('setupKeyInput')
            .type(InputType.Password)
            .backgroundColor($r('app.color.bg_field'))
            .fontColor($r('app.color.text_primary'))
            .onChange((value: string) => {
              this.keyInput = value;
            })
          Row({ space: 8 }) {
            Button($r('app.string.setup_key_save'))
              .id('setupKeySave')
              .fontColor($r('app.color.text_on_accent'))
              .backgroundColor($r('app.color.accent'))
              .enabled(this.keyInput.trim().length > 0)
              .onClick(() => {
                this.save();
              })
            if (this.hasKey) {
              Button($r('app.string.setup_key_cancel'))
                .backgroundColor($r('app.color.accent_soft'))
                .fontColor($r('app.color.accent'))
                .onClick(() => {
                  this.keyInput = '';
                  this.editing = false;
                })
            }
          }
        } else {
          Row({ space: 8 }) {
            Text(this.keyHint)
              .id('setupKeyHint')
              .fontSize(16)
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            Button($r('app.string.setup_key_change'))
              .backgroundColor($r('app.color.accent_soft'))
              .fontColor($r('app.color.accent'))
              .onClick(() => {
                this.editing = true;
              })
          }
          .width('100%')
        }

        this.demoButtons()

        if (this.notice !== '') {
          Text(this.notice)
            .id('setupNotice')
            .fontSize(14)
            .fontColor(this.noticeIsError ? $r('app.color.state_failed') : $r('app.color.text_secondary'))
            .width('100%')
        }
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 8, bottom: 16 })
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.bg_base'))
  }
}
