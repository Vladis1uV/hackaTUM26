import { AmbientBackground, FONT_DISPLAY, registerDisplayFont } from '../components/Ambient';
import { common } from '@kit.AbilityKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Capture, CaptureSource } from '../model/Capture';
import { OcrService } from '../services/OcrService';
import { Item } from '../model/Item';
import { DemoSetupPage } from './DemoSetupPage';
import { MorningPage } from './MorningPage';
import { PlansPage } from './PlansPage';
import { PlanGroupPage } from './PlanGroupPage';
import { CaptureDetailPage } from './CaptureDetailPage';
import { CAPTURE_ROUTE, MORNING_ROUTE, PLAN_GROUP_ROUTE, PLANS_ROUTE, SETUP_ROUTE } from './Routes';
import { withDemoItems } from '../data/DemoItems';
import { CaptureSink, GalleryIngest, IngestResult } from '../services/actions/GalleryIngest';
import { GalleryWatcher, WatchStatus } from '../services/actions/GalleryWatcher';
import { chooseRecognizer } from '../services/VisionKitRecognizer';
import { AppStores } from './AppStores';
import { OPEN_MORNING, OPEN_SCREEN_REQUEST, screenOfRequest } from '../model/Launch';
import { Settings } from '../data/Settings';
import { DigestReport } from '../services/DigestService';
import { DigestNotifier } from '../services/actions/DigestNotifier';
import { DigestNotifyResult } from '../services/actions/DigestNotice';
import { NightOutcome, NightService, withArrivals } from '../services/actions/NightService';
import { ImageKeeper } from '../data/ImageKeeper';
import { MorningLists, morningLists } from '../services/actions/Ranking';
import { OpenAiNightRanker } from '../services/understanding/OpenAiNightRanker';
import { FeedEntry, feedEntries } from '../components/FeedFormat';
import { DayHeading, FeedRow, MorningButton, SimulateNightControl } from '../components/HomeParts';
import { EmptyState, Toast } from '../components/Parts';
import { Icon, ICON_LIST, ICON_MOON } from '../components/Icon';
import { NightRunView } from '../components/NightRunView';
import { isSystemBuild } from '../components/BuildKind';

const TAG: string = 'HomePage';
/** How long the title must be held to open the demo setup. */
const SETUP_PRESS_MS: number = 1500;
/** How long a message stays at the bottom of the screen. */
const TOAST_MS: number = 4000;
/** The notification permission is asked for once per app start, before the first night run. */
let askedForNotifications: boolean = false;

/** Hands the gallery watcher's captures to the page, which saves them like any other. */
class PageSink implements CaptureSink {
  private readonly has: (uri: string) => boolean;
  private readonly put: (capture: Capture) => boolean;

  constructor(has: (uri: string) => boolean, put: (capture: Capture) => boolean) {
    this.has = has;
    this.put = put;
  }

  hasImage(uri: string): boolean {
    return this.has(uri);
  }

  add(capture: Capture): boolean {
    return this.put(capture);
  }
}

function errorMessage(e: Object): string {
  const message: string | undefined = (e as Error).message;
  return message !== undefined && message.length > 0 ? message : JSON.stringify(e);
}

/**
 * Home: the Morning button, a new note, the simulated night run, and everything saved so far,
 * newest first. The ordinary build (phone) has two buttons that add a photo or a screenshot.
 * The system build (emulator) has none: the gallery is watched and new images arrive by themselves.
 */
@Entry
@Component
struct Index {
  /** The whole inbox, oldest first, exactly as stored. Shared with the digest page. */
  @Provide('inbox') captures: Capture[] = [];
  /** All tasks and plans, as stored, shared with the Morning and Plans screens. */
  @Provide('items') items: Item[] = [];
  @State noteText: string = '';
  @State busy: boolean = false;
  /** The message at the bottom of the screen: a resource, or a service message shown as it is. */
  @State notice: ResourceStr = '';
  /** True while the simulated night run works; the night screen covers everything. */
  @State running: boolean = false;

  /** Both stores, made once here and handed to the other screens. */
  private stores: AppStores | undefined = undefined;
  private watcher: GalleryWatcher | undefined = undefined;
  private settings: Settings | undefined = undefined;
  /** Keeps a copy of a picked image (ordinary build) outside the backed-up folders, so its capture can show it later. */
  private images: ImageKeeper | undefined = undefined;
  private readonly notifier: DigestNotifier = new DigestNotifier();
  private noticeTimer: number = -1;
  private readonly pages: NavPathStack = new NavPathStack();
  /**
   * A launch's request to open a screen, set by EntryAbility (model/Launch.ets,
   * OPEN_SCREEN_REQUEST), for example a tap on the digest notification.
   */
  @StorageProp('openScreenRequest') @Watch('onScreenRequest') screenRequest: string = '';
  private readonly ocr: OcrService = new OcrService();
  /** The system build (emulator), where gallery photos can become captures by themselves. */
  private readonly systemBuild: boolean = isSystemBuild();
  /**
   * System build only: why new photos do not arrive by themselves, or 'watching' when they do
   * (also before the watcher has answered). The system build has no picker; the page says
   * what is wrong instead and promises nothing it cannot do.
   */
  @State galleryStatus: WatchStatus = 'watching';

  aboutToAppear(): void {
    registerDisplayFont(this.getUIContext());
    const context: Context | undefined = this.getUIContext().getHostContext();
    if (context === undefined) {
      hilog.error(0x0001, TAG, 'no host context; inbox unavailable');
      this.showError($r('app.string.notice_storage_unavailable'));
      return;
    }
    try {
      this.settings = new Settings(context);
    } catch (e) {
      hilog.error(0x0001, TAG, 'settings unavailable: %{public}s', JSON.stringify(e));
    }
    const stores: AppStores = new AppStores(context.filesDir);
    // The database folder, not the files folder: the system backup takes the files folders.
    this.images = new ImageKeeper(context.databaseDir);
    this.stores = stores;
    this.captures = stores.captures.load();
    this.items = this.loadItems(stores);
    if (this.systemBuild) {
      this.startWatching(context as common.UIAbilityContext);
    }
    // A cold start from the notification: the request was set before this page loaded.
    this.onScreenRequest();
  }

  aboutToDisappear(): void {
    clearTimeout(this.noticeTimer);
    if (this.watcher !== undefined) {
      this.watcher.stop();
      this.watcher = undefined;
    }
  }

  /**
   * The stored tasks and plans. On the very first start the mock user's demo items are added,
   * so the Morning screen is full before the first night run; they are labelled as demo data
   * and can be removed there.
   */
  private loadItems(stores: AppStores): Item[] {
    const items: Item[] = stores.items.load();
    if (!stores.items.isFirstStart()) {
      return items;
    }
    const withDemo: Item[] = withDemoItems(items, Date.now());
    try {
      stores.items.save(withDemo);
    } catch (e) {
      hilog.error(0x0001, TAG, 'saving the demo items failed: %{public}s', JSON.stringify(e));
    }
    return withDemo;
  }

  /** System build: new gallery photos become captures by themselves (GalleryWatcher). */
  private startWatching(context: common.UIAbilityContext): void {
    const sink: PageSink = new PageSink(
      (uri: string) => this.captures.some((c: Capture) => c.imageUri === uri),
      (capture: Capture) => this.persistCapture(capture));
    // On the emulator the OpenAI model reads the image, with the key from Demo setup; it is read
    // on every image, so a key entered after the watcher started is used as well.
    const ingest: GalleryIngest = new GalleryIngest(
      chooseRecognizer(() => this.settings !== undefined ? this.settings.getOpenAiApiKey() : ''), sink,
      () => util.generateRandomUUID(), () => Date.now());
    const watcher: GalleryWatcher = new GalleryWatcher(ingest, (result: IngestResult) => {
      if (result.added > 0) {
        this.showInfo($r('app.string.notice_gallery_added', result.added));
      }
    });
    this.watcher = watcher;
    watcher.start(context).then((status: WatchStatus) => {
      hilog.info(0x0001, TAG, 'gallery watcher: %{public}s', status);
      this.galleryStatus = status;
    });
  }

  /**
   * Opens the screen a launch asked for. The Morning screen is shown, not stacked twice. The
   * request is then cleared, so a root page recreated in the same process does not act on it
   * again without another tap.
   */
  onScreenRequest(): void {
    if (screenOfRequest(this.screenRequest) !== OPEN_MORNING) {
      return;
    }
    this.openMorning();
    AppStorage.set<string>(OPEN_SCREEN_REQUEST, '');
  }

  /** Shows a message at the bottom of the screen for a few seconds. */
  private showInfo(message: ResourceStr): void {
    clearTimeout(this.noticeTimer);
    this.notice = message;
    this.noticeTimer = setTimeout(() => {
      this.notice = '';
    }, TOAST_MS);
  }

  private showError(message: ResourceStr): void {
    this.showInfo(message);
  }

  private feed(): FeedEntry[] {
    return feedEntries(this.captures, Date.now());
  }

  private openMorning(): void {
    if (this.pages.getIndexByName(MORNING_ROUTE).length > 0) {
      this.pages.popToName(MORNING_ROUTE);
    } else {
      this.pages.pushPathByName(MORNING_ROUTE, null);
    }
  }

  /** What the Morning button says under its name. */
  private morningSubtitle(lists: MorningLists): ResourceStr {
    const fresh: number = lists.fromLastNight.length;
    if (fresh > 0) {
      return fresh === 1 ? $r('app.string.morning_button_fresh_one') : $r('app.string.morning_button_fresh', fresh);
    }
    const earlier: number = lists.earlier.length;
    if (earlier > 0) {
      return earlier === 1 ? $r('app.string.morning_button_earlier_one') :
        $r('app.string.morning_button_earlier', earlier);
    }
    return $r('app.string.morning_button_none');
  }

  private async askForNotificationsOnce(context: common.UIAbilityContext): Promise<void> {
    if (askedForNotifications) {
      return;
    }
    askedForNotifications = true;
    await this.notifier.requestPermission(context);
  }

  /** The simulated overnight run: one call to the night service, which ranks and saves. */
  private async runNight(): Promise<void> {
    // The lock is taken before the first await, so a second tap cannot start a second run.
    if (this.running || this.busy) {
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
    try {
      const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
      await this.askForNotificationsOnce(context);
      // The run reads the inbox again before it saves, so a photo the gallery watcher saves
      // while the model works is not overwritten by the inbox the run started with.
      const service: NightService = new NightService(new OpenAiNightRanker(), this.stores,
        (report: DigestReport): Promise<DigestNotifyResult> => this.notifier.notify(context, report), undefined,
        () => this.captures);
      const outcome: NightOutcome = await service.run(this.captures, this.items, key, Date.now());
      this.captures = this.afterRun(outcome.captures);
      this.items = outcome.items;
      hilog.info(0x0001, TAG, 'night run ok=%{public}s sent=%{public}d tasks=%{public}d plans=%{public}d saved=%{public}s',
        String(outcome.ok), outcome.sent, outcome.addedTasks, outcome.addedPlans, String(outcome.saved));
      if (!outcome.ok || !outcome.saved) {
        this.showError(outcome.message);
        return;
      }
      this.openMorning();
      const notice: DigestNotifyResult | undefined = outcome.notice;
      if (outcome.sent === 0) {
        this.showInfo($r('app.string.morning_run_nothing'));
      } else if (notice !== undefined && (notice.status === 'notAllowed' || notice.status === 'failed')) {
        this.showInfo(notice.message);
      } else {
        this.showInfo($r('app.string.morning_run_done', outcome.addedTasks, outcome.addedPlans));
      }
    } finally {
      this.running = false;
    }
  }

  /**
   * The inbox to show after a run: the run's result plus anything saved after the run's own
   * save (it still tells the user before it returns). Such a late capture was saved from the
   * older list, so the merged inbox is written once more. No await between reading the
   * inbox and returning, so nothing can slip in between.
   */
  private afterRun(result: Capture[]): Capture[] {
    const merged: Capture[] = withArrivals(result, this.captures);
    if (merged !== result && this.stores !== undefined) {
      try {
        this.stores.captures.save(merged);
      } catch (e) {
        hilog.error(0x0001, TAG, 'saving after the run failed: %{public}s', JSON.stringify(e));
        this.showError(errorMessage(e as Object));
      }
    }
    return merged;
  }

  /** What the empty Home says will show up: only what this build can really bring in. */
  private emptyText(): Resource {
    if (!this.systemBuild) {
      return $r('app.string.home_empty_manual');
    }
    return this.galleryStatus === 'watching' ? $r('app.string.home_empty_auto') : $r('app.string.home_empty_notes');
  }

  private openSetup(): void {
    if (!this.running) {
      this.pages.pushPathByName(SETUP_ROUTE, null);
    }
  }

  /** Appends a capture and writes the inbox. On failure the inbox on disk and on screen stays as it was. */
  private persist(source: CaptureSource, text: string): boolean {
    return this.persistCapture({
      id: util.generateRandomUUID(),
      createdAt: Date.now(),
      source: source,
      text: text,
      status: 'new'
    });
  }

  private persistCapture(capture: Capture): boolean {
    if (this.stores === undefined) {
      this.showError($r('app.string.notice_storage_unavailable'));
      return false;
    }
    const next: Capture[] = this.captures.concat([capture]);
    try {
      this.stores.captures.save(next);
    } catch (e) {
      hilog.error(0x0001, TAG, 'save failed: %{public}s', JSON.stringify(e));
      this.showError(errorMessage(e as Object));
      return false;
    }
    this.captures = next;
    return true;
  }

  private saveNote(): void {
    const text: string = this.noteText.trim();
    if (text.length === 0) {
      this.showError($r('app.string.notice_note_empty'));
      return;
    }
    if (this.persist('note', text)) {
      this.noteText = '';
      this.getUIContext().getFocusController().clearFocus();
      this.showInfo($r('app.string.notice_note_saved'));
    }
  }

  /**
   * Picks one image through the system picker, reads its text on the device and stores it.
   * A screenshot goes through the same path; only the stored source differs.
   */
  private async saveImage(source: CaptureSource): Promise<void> {
    if (!this.ocr.isSupported()) {
      this.showError($r('app.string.notice_ocr_unsupported'));
      return;
    }
    this.busy = true;
    try {
      const options: photoAccessHelper.PhotoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
      options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      options.maxSelectNumber = 1;
      const picker: photoAccessHelper.PhotoViewPicker = new photoAccessHelper.PhotoViewPicker();
      const result: photoAccessHelper.PhotoSelectResult = await picker.select(options);
      if (result.photoUris.length === 0) {
        // The user closed the picker; nothing to report.
        return;
      }
      this.showInfo($r('app.string.notice_recognising'));
      const text: string = await this.ocr.recognizeFromUri(result.photoUris[0]);
      if (text.length === 0) {
        this.showError($r('app.string.notice_no_text'));
        return;
      }
      // The picker's uri can be read only for a while, so a copy is kept in the app's files
      // for the capture's detail screen. Without a copy the capture is saved all the same.
      const id: string = util.generateRandomUUID();
      const keeper: ImageKeeper | undefined = this.images;
      const kept: string = keeper === undefined ? '' : keeper.keep(result.photoUris[0], id);
      const capture: Capture = { id: id, createdAt: Date.now(), source: source, text: text, status: 'new' };
      if (kept.length > 0) {
        capture.imageUri = kept;
      }
      if (this.persistCapture(capture)) {
        this.showInfo(source === 'screenshot' ? $r('app.string.notice_screenshot_saved') :
          $r('app.string.notice_photo_saved'));
      } else if (keeper !== undefined) {
        keeper.drop(kept);
      }
    } catch (e) {
      hilog.error(0x0001, TAG, 'photo capture failed: %{public}s', JSON.stringify(e));
      this.showError(errorMessage(e as Object));
    } finally {
      this.busy = false;
    }
  }

  @Builder
  routes(name: string, param: Object) {
    if (name === MORNING_ROUTE) {
      MorningPage({ pages: this.pages, stores: this.stores })
    } else if (name === PLANS_ROUTE) {
      PlansPage({ pages: this.pages })
    } else if (name === PLAN_GROUP_ROUTE) {
      PlanGroupPage({ pages: this.pages, stores: this.stores, group: param as string })
    } else if (name === CAPTURE_ROUTE) {
      CaptureDetailPage({ pages: this.pages, captureId: param as string })
    } else if (name === SETUP_ROUTE) {
      DemoSetupPage({ pages: this.pages })
    }
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Navigation(this.pages) {
        this.home()
      }
      .hideTitleBar(true)
      .mode(NavigationMode.Stack)
      .navDestination(this.routes)
      .backgroundColor($r('app.color.bg_base'))

      if (this.notice !== '') {
        Toast(this.notice, false, () => {
        })
      }
      if (this.running) {
        NightRunView()
          .transition(TransitionEffect.OPACITY.animation({ duration: 300 }))
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_base'))
  }

  /** The top row: the app's name (holding it opens the hidden demo setup) and the way to Plans. */
  @Builder
  header() {
    Row() {
      Text($r('app.string.app_title'))
        .id('homeTitle')
        .fontFamily(FONT_DISPLAY)
        .fontSize(20)
        .lineHeight(26)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .gesture(LongPressGesture({ duration: SETUP_PRESS_MS }).onAction(() => {
          this.openSetup();
        }))
      Blank()
      Button({ type: ButtonType.Capsule }) {
        Row({ space: 8 }) {
          Icon(ICON_LIST, 20, $r('app.color.accent'), 1.75)
          Text($r('app.string.home_plans'))
            .fontSize(14)
            .lineHeight(20)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.accent'))
        }
        .padding({ left: 12, right: 12 })
      }
      .id('openPlans')
      .height(44)
      .backgroundColor(Color.Transparent)
      .onClick(() => {
        this.pages.pushPathByName(PLANS_ROUTE, null);
      })
    }
    .width('100%')
    .height(48)
    .padding({ left: 24, right: 8 })
  }

  /** The "New note" card: the field and Save. */
  @Builder
  noteCard() {
    Column({ space: 12 }) {
      Text($r('app.string.note_label'))
        .fontSize(16)
        .lineHeight(22)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .width('100%')
      TextArea({ text: this.noteText, placeholder: $r('app.string.note_hint') })
        .id('noteInput')
        .height(72)
        .fontSize(14)
        .fontColor($r('app.color.text_primary'))
        .placeholderColor($r('app.color.text_secondary'))
        .placeholderFont({ size: 14 })
        .backgroundColor($r('app.color.bg_field'))
        .borderRadius(16)
        .padding(12)
        .enabled(!this.busy)
        .onChange((value: string) => {
          this.noteText = value;
        })
      Row() {
        Blank()
        Button($r('app.string.note_save'))
          .id('saveNote')
          .height(44)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.accent'))
          .backgroundColor($r('app.color.accent_soft'))
          .padding({ left: 24, right: 24 })
          .enabled(!this.busy && this.noteText.trim().length > 0)
          .onClick(() => {
            this.saveNote();
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .borderRadius(24)
    .backgroundColor($r('app.color.bg_surface'))
    .shadow({ radius: 20, color: $r('app.color.shadow_1'), offsetY: 6 })
  }

  /** Ordinary build only: an image is added by hand, because the gallery is not watched. */
  @Builder
  imageButtons() {
    Row({ space: 8 }) {
      Button($r('app.string.add_photo'))
        .id('pickPhoto')
        .height(44)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.accent'))
        .backgroundColor($r('app.color.accent_soft'))
        .enabled(!this.busy)
        .layoutWeight(1)
        .onClick(() => {
          this.saveImage('photo');
        })
      Button($r('app.string.add_screenshot'))
        .id('pickScreenshot')
        .height(44)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.accent'))
        .backgroundColor($r('app.color.accent_soft'))
        .enabled(!this.busy)
        .layoutWeight(1)
        .onClick(() => {
          this.saveImage('screenshot');
        })
      if (this.busy) {
        LoadingProgress()
          .width(24)
          .height(24)
          .color($r('app.color.accent'))
      }
    }
    .width('100%')
  }

  @Builder
  home() {
    Column() {
      AmbientBackground()
      this.header()
      Column() {
        MorningButton(this.morningSubtitle(morningLists(this.items)), morningLists(this.items).fromLastNight.length,
          () => {
            this.openMorning();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8 })

      List() {
        ListItem() {
          this.noteCard()
        }
        .margin({ bottom: 12 })

        if (!this.systemBuild) {
          ListItem() {
            this.imageButtons()
          }
          .margin({ bottom: 12 })
        } else if (this.galleryStatus !== 'watching') {
          ListItem() {
            Text(this.galleryStatus === 'denied' ? $r('app.string.notice_gallery_denied') :
              $r('app.string.notice_gallery_failed'))
              .id('galleryProblem')
              .fontSize(12)
              .lineHeight(16)
              .fontColor($r('app.color.state_failed'))
              .width('100%')
              .padding({ left: 8, right: 8 })
          }
          .margin({ bottom: 12 })
        }

        ListItem() {
          SimulateNightControl(!this.busy && !this.running, () => {
            this.runNight();
          })
        }

        if (this.captures.length === 0) {
          ListItem() {
            EmptyState(ICON_MOON, $r('app.string.home_empty_title'),
              this.emptyText())
          }
          .margin({ top: 48 })
        } else {
          ForEach(this.feed(), (entry: FeedEntry) => {
            ListItem() {
              if (entry.capture === undefined) {
                DayHeading(entry.day)
              } else {
                FeedRow(entry.capture, () => {
                  this.pages.pushPathByName(CAPTURE_ROUTE, (entry.capture as Capture).id);
                })
              }
            }
          }, (entry: FeedEntry) => entry.key)
        }
      }
      .id('homeList')
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 16, right: 16 })
      .contentStartOffset(16)
      .contentEndOffset(16)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
  }
}
