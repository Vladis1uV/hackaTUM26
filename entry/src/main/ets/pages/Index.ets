import { AmbientBackground, FONT_DISPLAY, registerDisplayFont } from '../components/Ambient';
import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Capture } from '../model/Capture';
import { CaptureStore } from '../data/CaptureStore';
import { Settings } from '../data/Settings';
import { DemoSetupPage } from './DemoSetupPage';
import { CaptureDetailPage } from './CaptureDetailPage';
import { CAPTURE_ROUTE, SETUP_ROUTE } from './Routes';
import { CaptureSink, GalleryIngest, hasReadImage, IngestResult, mergedCapture } from '../services/actions/GalleryIngest';
import { GalleryWatcher, WatchStatus } from '../services/actions/GalleryWatcher';
import { chooseRecognizer } from '../services/understanding/OpenAiVisionRecognizer';
import { FeedEntry, feedEntries } from '../components/FeedFormat';
import { CallRow, DayHeading, FeedRow } from '../components/HomeParts';
import { CallRecord } from '../model/Calls';
import { CallLog } from '../services/actions/CallLog';
import { EmptyState, Toast } from '../components/Parts';
import { ICON_MOON } from '../components/Icon';
import { isSystemBuild } from '../components/BuildKind';
import { Suggestion } from '../model/Night';
import { SuggestionStore } from '../data/SuggestionStore';
import { closeSuggestion } from '../data/SuggestionRules';
import { CalendarService } from '../services/CalendarService';
import { searchLink } from '../widget/WidgetData';
import { updateWidgets } from '../widget/WidgetUpdater';
import { WIDGET_REQUEST, WidgetCommand, widgetCommandOf } from '../widget/WidgetRequest';

const TAG: string = 'HomePage';
/** Suggestions whose widget action is under way; a second tap on one is ignored. */
const actionsUnderWay: Set<string> = new Set<string>();

/** Closes one suggestion against what is stored now, so a Dismiss made meanwhile is not undone. */
function closeStored(store: SuggestionStore, id: string): void {
  const latest: Suggestion[] = store.load();
  if (closeSuggestion(latest, id, 'done')) {
    store.save(latest);
  }
}
/** How long the title must be held to open the demo setup. */
const SETUP_PRESS_MS: number = 1500;
/** How long a message stays at the bottom of the screen. */
const TOAST_MS: number = 4000;

/** Hands the gallery watcher's captures to the page, which saves them. */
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
 * Home: the photos and screenshots saved so far, newest first, with the text read from each.
 * New gallery images arrive by themselves (system build on the emulator). Holding the title
 * opens the hidden Demo setup. Until T-606 this is the whole app.
 */
@Entry
@Component
struct Index {
  /** The whole inbox, oldest first, exactly as stored. Shared with the detail page. */
  @Provide('inbox') captures: Capture[] = [];
  /** Last outcome, shown briefly at the bottom: a resource, or a service message as it is. */
  @State notice: ResourceStr = '';
  private readonly callsHeading: string = 'Calls today';
  /** Set by Demo setup when it changed the call log, so the list reloads the calls. */
  @StorageProp('callsChanged') @Watch('onCallsChanged') callsChanged: number = 0;
  /** Today's calls from the system call log (system build), newest first. */
  @State calls: CallRecord[] = [];
  /** Why new photos do not arrive by themselves, or 'watching' when they do. */
  @State galleryStatus: WatchStatus = 'watching';

  /** A widget button that opened the app (see widget/WidgetRequest.ets). */
  @StorageProp('widgetRequest') @Watch('onWidgetRequest') widgetRequest: string = '';

  private store: CaptureStore | undefined = undefined;
  private watcher: GalleryWatcher | undefined = undefined;
  private settings: Settings | undefined = undefined;
  private noticeTimer: number = -1;
  private readonly pages: NavPathStack = new NavPathStack();
  /** The system build watches the gallery; an ordinary build cannot, and says so. */
  private readonly systemBuild: boolean = isSystemBuild();

  aboutToAppear(): void {
    registerDisplayFont(this.getUIContext());
    const context: Context | undefined = this.getUIContext().getHostContext();
    if (context === undefined) {
      hilog.error(0x0001, TAG, 'no host context; inbox unavailable');
      this.show($r('app.string.notice_storage_unavailable'));
      return;
    }
    try {
      this.settings = new Settings(context);
    } catch (e) {
      hilog.error(0x0001, TAG, 'settings unavailable: %{public}s', JSON.stringify(e));
    }
    this.store = new CaptureStore(context.filesDir);
    this.captures = this.store.load();
    if (this.systemBuild) {
      this.startWatching(context as common.UIAbilityContext);
    } else {
      this.galleryStatus = 'failed';
    }
    // A cold start from the widget: the request was set before this page loaded.
    this.onWidgetRequest();
  }

  /**
   * Carries out a widget button: Add to calendar creates the event and marks the suggestion
   * done; Look it up opens a web search; Call back opens the Phone app with the number and marks
   * it done. Then every widget is redrawn. The request is cleared, so it runs once.
   */
  onWidgetRequest(): void {
    const command: WidgetCommand | undefined = widgetCommandOf(this.widgetRequest);
    if (command === undefined) {
      return;
    }
    hilog.info(0x0001, TAG, 'widget request %{public}s for %{public}s', command.action, command.suggestionId);
    AppStorage.set<string>(WIDGET_REQUEST, '');
    this.carryOut(command);
  }

  /**
   * The Phone app with the number on its dial pad; the person taps call themselves. Started
   * directly: on the emulator `call.makeCall` reports success but shows nothing.
   */
  private async openDialer(context: common.UIAbilityContext, phoneNumber: string): Promise<void> {
    await context.startAbility({
      bundleName: 'com.ohos.contacts',
      abilityName: 'com.ohos.contacts.MainAbility',
      uri: `tel:${phoneNumber}`
    });
  }

  /**
   * A widget tap brings PowerNap to the front. Another app started before that switch is over
   * ends up behind PowerNap, so the Phone app or the browser is started only after it.
   */
  private afterForeground(): Promise<void> {
    return new Promise<void>((resolve: () => void) => {
      setTimeout(resolve, 900);
    });
  }

  private async carryOut(command: WidgetCommand): Promise<void> {
    const context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const store: SuggestionStore = new SuggestionStore(context.filesDir);
    const all: Suggestion[] = store.load();
    const suggestion: Suggestion | undefined = all.find((s: Suggestion) => s.id === command.suggestionId);
    if (suggestion === undefined || suggestion.status !== 'open' || actionsUnderWay.has(suggestion.id)) {
      hilog.warn(0x0001, TAG, 'widget request for a suggestion that is not open: %{public}s', command.suggestionId);
      return;
    }
    actionsUnderWay.add(suggestion.id);
    try {
      if (command.action === 'calendar') {
        await new CalendarService().addEvent(context, {
          title: suggestion.title, start: suggestion.start, end: suggestion.end, location: suggestion.place,
          summary: suggestion.why
        });
        closeStored(store, suggestion.id);
        this.show($r('app.string.widget_added_to_calendar', suggestion.title));
      } else if (command.action === 'lookUp') {
        await this.afterForeground();
        await context.startAbility({ action: 'ohos.want.action.viewData', uri: searchLink(suggestion.searchQuery) });
        hilog.info(0x0001, TAG, 'browser opened');
      } else {
        // Opens the Phone app with the number filled in; the person taps call themselves.
        await this.afterForeground();
        await this.openDialer(context, suggestion.callNumber);
        hilog.info(0x0001, TAG, 'Phone app opened');
        closeStored(store, suggestion.id);
      }
    } catch (e) {
      hilog.error(0x0001, TAG, 'widget action %{public}s failed: %{public}s', command.action, JSON.stringify(e));
      this.show(errorMessage(e as Object));
    } finally {
      actionsUnderWay.delete(suggestion.id);
    }
    await updateWidgets(context);
  }

  onCallsChanged(): void {
    this.loadCalls();
  }

  /** Today's calls, for the list; quietly empty when the call log cannot be read. */
  private async loadCalls(): Promise<void> {
    if (!this.systemBuild) {
      return;
    }
    try {
      const all: CallRecord[] = await new CallLog(this.getUIContext().getHostContext() as common.UIAbilityContext)
        .recent(1);
      const midnight: Date = new Date();
      midnight.setHours(0, 0, 0, 0);
      this.calls = all.filter((c: CallRecord) => c.direction === 'in' && c.time >= midnight.getTime());
    } catch (e) {
      hilog.warn(0x0001, TAG, 'calls unavailable: %{public}s', JSON.stringify(e));
    }
  }

  /** Back in the foreground: pick up what was added to the gallery meanwhile. */
  onPageShow(): void {
    this.loadCalls();
    const context: Context | undefined = this.getUIContext().getHostContext();
    if (this.watcher !== undefined && this.galleryStatus === 'watching' && context !== undefined) {
      this.watcher.catchUp(context);
    }
  }

  aboutToDisappear(): void {
    clearTimeout(this.noticeTimer);
    if (this.watcher !== undefined) {
      this.watcher.stop();
      this.watcher = undefined;
    }
  }

  /** New gallery photos become captures by themselves (GalleryWatcher). */
  private startWatching(context: common.UIAbilityContext): void {
    const sink: PageSink = new PageSink(
      (uri: string) => this.store !== undefined && hasReadImage(this.store.load(), uri),
      (capture: Capture) => this.persistCapture(capture));
    // The OpenAI model reads the image, with the key from Demo setup; it is chosen for every
    // image, so a key entered after the watcher started is used as well.
    const ingest: GalleryIngest = new GalleryIngest(
      () => chooseRecognizer(this.settings !== undefined ? this.settings.getOpenAiApiKey() : ''), sink,
      () => util.generateRandomUUID(), () => Date.now());
    const watcher: GalleryWatcher = new GalleryWatcher(ingest, (result: IngestResult) => {
      if (result.added > 0) {
        this.show($r('app.string.notice_gallery_added', result.added));
      }
    });
    this.watcher = watcher;
    watcher.start(context).then((status: WatchStatus) => {
      hilog.info(0x0001, TAG, 'gallery watcher: %{public}s', status);
      this.galleryStatus = status;
      if (status === 'watching') {
        watcher.catchUp(context);
      }
    });
  }

  private show(message: ResourceStr): void {
    this.notice = message;
    clearTimeout(this.noticeTimer);
    this.noticeTimer = setTimeout(() => {
      this.notice = '';
    }, TOAST_MS);
  }

  /**
   * Merges a capture into the latest inbox on disk (another writer, the night run, may have saved
   * since this page last loaded) and saves. On failure the inbox on disk and on screen stays as it was.
   */
  private persistCapture(capture: Capture): boolean {
    if (this.store === undefined) {
      this.show($r('app.string.notice_storage_unavailable'));
      return false;
    }
    const latest: Capture[] = this.store.load();
    const next: Capture[] | undefined = mergedCapture(latest, capture);
    if (next === undefined) {
      this.captures = latest;
      return true;
    }
    try {
      this.store.save(next);
    } catch (e) {
      hilog.error(0x0001, TAG, 'save failed: %{public}s', JSON.stringify(e));
      this.show(errorMessage(e as Object));
      return false;
    }
    this.captures = next;
    return true;
  }

  private feed(): FeedEntry[] {
    return feedEntries(this.captures, Date.now());
  }

  @Builder
  routes(name: string, param: Object) {
    if (name === CAPTURE_ROUTE) {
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
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_base'))
  }

  /** The top row: the app's name; holding it opens the hidden Demo setup. */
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
          this.pages.pushPathByName(SETUP_ROUTE, null);
        }))
      Blank()
    }
    .width('100%')
    .height(48)
    .padding({ left: 24, right: 8 })
  }

  @Builder
  home() {
    Column() {
      AmbientBackground()
      this.header()

      List() {
        if (this.galleryStatus !== 'watching') {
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

        if (this.calls.length > 0) {
          ListItem() {
            DayHeading(this.callsHeading)
          }
          ForEach(this.calls, (call: CallRecord) => {
            ListItem() {
              CallRow(call)
            }
          }, (call: CallRecord) => `call-${call.id}`)
        }

        if (this.captures.length === 0) {
          ListItem() {
            EmptyState(ICON_MOON, $r('app.string.home_empty_title'), $r('app.string.home_empty_auto'))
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
