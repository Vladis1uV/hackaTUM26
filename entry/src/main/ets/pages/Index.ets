import { common } from '@kit.AbilityKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Capture, CaptureSource } from '../model/Capture';
import { OcrService } from '../services/OcrService';
import { CaptureRow } from '../components/CaptureRow';
import { Item } from '../model/Item';
import { DemoSetupPage } from './DemoSetupPage';
import { MorningPage } from './MorningPage';
import { PlansPage } from './PlansPage';
import { MORNING_ROUTE, PLANS_ROUTE, SETUP_ROUTE } from './Routes';
import { withDemoItems } from '../data/DemoItems';
import { CaptureSink, GalleryIngest, IngestResult } from '../services/actions/GalleryIngest';
import { GalleryWatcher, WatchStatus } from '../services/actions/GalleryWatcher';
import { chooseRecognizer } from '../services/VisionKitRecognizer';
import { AppStores } from './AppStores';
import { OPEN_MORNING, OPEN_SCREEN_REQUEST, screenOfRequest } from '../model/Launch';
import { inDemoMode, realCaptures } from '../components/DemoLabels';
import { isSystemBuild } from '../components/BuildKind';

const TAG: string = 'TodayPage';

/**
 * Local midnight that starts today, and the one that starts tomorrow. Built from calendar
 * fields rather than by adding 24 hours, so a daylight-saving change (a 23- or 25-hour day)
 * does not move the boundary.
 */
function todayBounds(): number[] {
  const now: Date = new Date();
  const from: number = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
  const to: number = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1).getTime();
  return [from, to];
}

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

/** Today: save a photo (text recognised on the device) or a typed note, and see today's list. */
@Entry
@Component
struct Index {
  /** The whole inbox, oldest first, exactly as stored. Shared with the digest page. */
  @Provide('inbox') captures: Capture[] = [];
  /** All tasks and plans, as stored, shared with the Morning and Plans screens. */
  @Provide('items') items: Item[] = [];
  @State noteText: string = '';
  @State busy: boolean = false;
  /** Last outcome shown under the inputs: a resource, or a service message shown as it is. */
  @State notice: ResourceStr = '';
  @State noticeIsError: boolean = false;

  /** Both stores, made once here and handed to the other screens. */
  private stores: AppStores | undefined = undefined;
  private watcher: GalleryWatcher | undefined = undefined;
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
   * True only once the gallery watcher has started. The picker is hidden only then, so a
   * system build without a running watcher still has a way to add an image.
   */
  @State watchingGallery: boolean = false;

  aboutToAppear(): void {
    const context: Context | undefined = this.getUIContext().getHostContext();
    if (context === undefined) {
      hilog.error(0x0001, TAG, 'no host context; inbox unavailable');
      this.showError($r('app.string.notice_storage_unavailable'));
      return;
    }
    const stores: AppStores = new AppStores(context.filesDir);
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
    const ingest: GalleryIngest = new GalleryIngest(chooseRecognizer(), sink,
      () => util.generateRandomUUID(), () => Date.now());
    const watcher: GalleryWatcher = new GalleryWatcher(ingest, (result: IngestResult) => {
      if (result.added > 0) {
        this.showInfo($r('app.string.notice_gallery_added', result.added));
      }
    });
    this.watcher = watcher;
    watcher.start(context).then((status: WatchStatus) => {
      hilog.info(0x0001, TAG, 'gallery watcher: %{public}s', status);
      this.watchingGallery = status === 'watching';
      if (status === 'denied') {
        this.showError($r('app.string.notice_gallery_denied'));
      }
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
    if (this.pages.getIndexByName(MORNING_ROUTE).length > 0) {
      this.pages.popToName(MORNING_ROUTE);
    } else {
      this.pages.pushPathByName(MORNING_ROUTE, null);
    }
    AppStorage.set<string>(OPEN_SCREEN_REQUEST, '');
  }

  private todayCaptures(): Capture[] {
    const bounds: number[] = todayBounds();
    const from: number = bounds[0];
    const to: number = bounds[1];
    // Demo history and simulated calls are not something the user saved, so Today leaves them out.
    return realCaptures(this.captures)
      .filter((c: Capture) => c.createdAt >= from && c.createdAt < to)
      .reverse();
  }

  private showInfo(message: ResourceStr): void {
    this.notice = message;
    this.noticeIsError = false;
  }

  private showError(message: ResourceStr): void {
    this.notice = message;
    this.noticeIsError = true;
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
      if (this.persist(source, text)) {
        this.showInfo(source === 'screenshot' ? $r('app.string.notice_screenshot_saved') :
          $r('app.string.notice_photo_saved'));
      }
    } catch (e) {
      hilog.error(0x0001, TAG, 'photo capture failed: %{public}s', JSON.stringify(e));
      this.showError(errorMessage(e as Object));
    } finally {
      this.busy = false;
    }
  }

  @Builder
  routes(name: string) {
    if (name === MORNING_ROUTE) {
      MorningPage({ pages: this.pages, stores: this.stores })
    } else if (name === PLANS_ROUTE) {
      PlansPage({ stores: this.stores })
    } else if (name === SETUP_ROUTE) {
      DemoSetupPage()
    }
  }

  build() {
    Navigation(this.pages) {
      this.today()
    }
    .hideTitleBar(true)
    .mode(NavigationMode.Stack)
    .navDestination(this.routes)
  }

  @Builder
  today() {
    Column({ space: 12 }) {
      Text($r('app.string.today_title'))
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.primary_text'))
        .width('100%')

      if (inDemoMode(this.captures)) {
        Text($r('app.string.demo_banner'))
          .id('demoBanner')
          .fontSize(13)
          .fontColor($r('app.color.demo_label_text'))
          .backgroundColor($r('app.color.demo_label_background'))
          .borderRadius(8)
          .padding(8)
          .width('100%')
      }

      if (this.systemBuild && this.watchingGallery) {
        Text($r('app.string.gallery_watched'))
          .id('galleryWatched')
          .fontSize(14)
          .fontColor($r('app.color.secondary_text'))
          .width('100%')
      } else {
        Button($r('app.string.pick_photo'))
          .id('pickPhoto')
          .width('100%')
          .enabled(!this.busy)
          .onClick(() => {
            this.saveImage('photo');
          })

        Button($r('app.string.pick_screenshot'))
          .id('pickScreenshot')
          .width('100%')
          .enabled(!this.busy)
          .onClick(() => {
            this.saveImage('screenshot');
          })
      }

      TextArea({ text: this.noteText, placeholder: $r('app.string.note_placeholder') })
        .id('noteInput')
        .height(96)
        .enabled(!this.busy)
        .onChange((value: string) => {
          this.noteText = value;
        })

      Button($r('app.string.save_note'))
        .id('saveNote')
        .width('100%')
        .enabled(!this.busy && this.noteText.trim().length > 0)
        .onClick(() => {
          this.saveNote();
        })

      if (this.busy) {
        LoadingProgress()
          .width(32)
          .height(32)
      }

      if (this.notice !== '') {
        Text(this.notice)
          .id('notice')
          .fontSize(14)
          .fontColor(this.noticeIsError ? $r('app.color.error_text') : $r('app.color.secondary_text'))
          .width('100%')
      }

      Text($r('app.string.saved_today'))
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.primary_text'))
        .width('100%')
        .margin({ top: 8 })

      if (this.todayCaptures().length === 0) {
        Text($r('app.string.nothing_today'))
          .fontSize(14)
          .fontColor($r('app.color.secondary_text'))
          .width('100%')
      } else {
        List({ space: 8 }) {
          ForEach(this.todayCaptures(), (capture: Capture) => {
            ListItem() {
              CaptureRow(capture)
            }
          }, (capture: Capture) => capture.id)
        }
        .id('todayList')
        .layoutWeight(1)
        .width('100%')
      }

      Blank()

      Button($r('app.string.open_morning'))
        .id('openMorning')
        .width('100%')
        .enabled(!this.busy)
        .onClick(() => {
          this.pages.pushPathByName(MORNING_ROUTE, null);
        })
    }
    .width('100%')
    .height('100%')
    .padding(16)
    .backgroundColor($r('app.color.page_background'))
  }
}
