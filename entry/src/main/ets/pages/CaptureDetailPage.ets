import { AmbientBackground } from '../components/Ambient';
import { Capture } from '../model/Capture';
import { Item } from '../model/Item';
import { captureState, shortDayTime } from '../components/FeedFormat';
import { OutcomeRow, SectionHeading } from '../components/ItemCard';
import { captureOutcome, itemsOfCapture } from '../components/ItemFormat';
import { DemoMark, SimulatedChip } from '../components/Chips';
import { Icon, ICON_ALERT } from '../components/Icon';
import { ScreenHeader, sourceIcon, sourceLabel, StateIndicator } from '../components/Parts';
import { groupName } from './PlansPage';
import { MORNING_ROUTE, PLAN_GROUP_ROUTE } from './Routes';

/**
 * One saved thing: the original (for a photo or screenshot), the text the phone has of it,
 * and what the night run made of it: a task, a plan, or nothing.
 */
@Component
export struct CaptureDetailPage {
  @Consume('inbox') captures: Capture[];
  @Consume('items') items: Item[];
  /** The app's navigation stack. */
  pages: NavPathStack | undefined = undefined;
  captureId: string = '';
  /** True when the picture could not be loaded (moved, deleted, no longer readable); the placeholder is shown. */
  @State imageFailed: boolean = false;

  private capture(): Capture | undefined {
    return this.captures.find((c: Capture) => c.id === this.captureId);
  }

  /** The tasks and plans that came from this capture, open or done. */
  private outcomes(): Item[] {
    return itemsOfCapture(this.captureId, this.items);
  }

  private outcomeLabel(item: Item): Resource {
    if (item.type === 'plan') {
      return item.status === 'open' ? $r('app.string.outcome_plan', groupName(item.group)) :
        $r('app.string.outcome_plan_done', groupName(item.group));
    }
    return item.status === 'open' ? $r('app.string.outcome_task') : $r('app.string.outcome_task_done');
  }

  private isImage(capture: Capture): boolean {
    return capture.source === 'photo' || capture.source === 'screenshot';
  }

  private textHeading(capture: Capture): Resource {
    if (this.isImage(capture)) {
      return $r('app.string.detail_read');
    }
    return capture.source === 'note' ? $r('app.string.detail_wrote') : $r('app.string.detail_came_in');
  }

  private open(item: Item): void {
    if (this.pages === undefined) {
      return;
    }
    if (item.type === 'plan') {
      this.pages.pushPathByName(PLAN_GROUP_ROUTE, item.group);
    } else {
      this.pages.pushPathByName(MORNING_ROUTE, null);
    }
  }

  /**
   * The picture itself when the capture has one that can still be loaded: the gallery asset on
   * the system build, the kept copy on the ordinary build. Otherwise a placeholder that says
   * what it was (an older capture without a picture, or a picture that is gone).
   */
  @Builder
  original(capture: Capture) {
    if (capture.imageUri !== undefined && capture.imageUri.length > 0 && !this.imageFailed) {
      Image(capture.imageUri)
        .id('detailImage')
        .objectFit(ImageFit.Cover)
        .width('100%')
        .height(200)
        .borderRadius(16)
        .backgroundColor($r('app.color.bg_field'))
        .onError(() => {
          this.imageFailed = true;
        })
    } else {
      Column({ space: 8 }) {
        Icon(sourceIcon(capture.source), 28, $r('app.color.text_secondary'), 1.5)
        Text(capture.source === 'photo' ? $r('app.string.detail_original_photo') :
          $r('app.string.detail_original_screenshot'))
          .fontSize(12)
          .lineHeight(16)
          .fontColor($r('app.color.text_secondary'))
      }
      .width('100%')
      .height(200)
      .justifyContent(FlexAlign.Center)
      .borderRadius(16)
      .backgroundColor($r('app.color.bg_field'))
    }
  }

  @Builder
  failedBox(capture: Capture) {
    Row({ space: 12 }) {
      Icon(ICON_ALERT, 20, $r('app.color.state_failed'), 1.75)
      Column({ space: 2 }) {
        Text($r('app.string.state_failed'))
          .fontSize(14)
          .lineHeight(20)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
        if (capture.error !== undefined && capture.error.length > 0) {
          Text(capture.error)
            .id('detailError')
            .fontSize(14)
            .lineHeight(20)
            .fontColor($r('app.color.text_secondary'))
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .padding(16)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_surface'))
    .shadow({ radius: 20, color: $r('app.color.shadow_1'), offsetY: 6 })
  }

  @Builder
  content(capture: Capture) {
    Column({ space: 16 }) {
      if (this.isImage(capture)) {
        this.original(capture)
      }

      Row({ space: 8 }) {
        StateIndicator(captureState(capture))
        if (capture.demo === true) {
          DemoMark()
        }
        Blank()
        Text($r('app.string.saved_at', shortDayTime(capture.createdAt)))
          .id('detailSaved')
          .fontSize(12)
          .lineHeight(16)
          .fontColor($r('app.color.text_secondary'))
      }
      .width('100%')
      .padding({ left: 8, right: 8 })

      Column({ space: 8 }) {
        Row({ space: 8 }) {
          Text(this.textHeading(capture))
            .fontSize(12)
            .lineHeight(16)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_secondary'))
          if (capture.recognitionSimulated === true) {
            SimulatedChip()
          }
        }
        .width('100%')
        .padding({ left: 8, right: 8 })

        Text(capture.text)
          .id('detailText')
          .fontSize(14)
          .lineHeight(20)
          .fontColor($r('app.color.text_primary'))
          .width('100%')
          .padding(16)
          .borderRadius(16)
          .backgroundColor($r('app.color.bg_surface'))
          .shadow({ radius: 20, color: $r('app.color.shadow_1'), offsetY: 6 })
        if (capture.status === 'failed') {
          this.failedBox(capture)
        }
      }
      .width('100%')

      Column({ space: 8 }) {
        SectionHeading($r('app.string.detail_became'))
        if (captureOutcome(capture, this.items) === 'items') {
          ForEach(this.outcomes(), (item: Item) => {
            OutcomeRow(item.status === 'open' ? 'item' : 'done', this.outcomeLabel(item), item.title, () => {
              this.open(item);
            })
          }, (item: Item) => `${item.id}|${item.status}`)
        } else if (captureOutcome(capture, this.items) === 'waiting') {
          OutcomeRow('waiting', $r('app.string.outcome_waiting'), $r('app.string.outcome_waiting_title'), () => {
          })
        } else if (captureOutcome(capture, this.items) === 'retry') {
          OutcomeRow('waiting', $r('app.string.outcome_waiting'), $r('app.string.outcome_retry_title'), () => {
          })
        } else {
          OutcomeRow('nothing', $r('app.string.outcome_nothing'), $r('app.string.outcome_nothing_title'), () => {
          })
        }
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 24 })
  }

  build() {
    NavDestination() {
      Column() {
        AmbientBackground()
        ScreenHeader(this.capture() === undefined ? '' : sourceLabel((this.capture() as Capture).source), () => {
          if (this.pages !== undefined) {
            this.pages.pop();
          }
        })
        if (this.capture() === undefined) {
          Text($r('app.string.detail_missing'))
            .fontSize(14)
            .lineHeight(20)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')
            .padding(24)
        } else {
          Scroll() {
            this.content(this.capture() as Capture)
          }
          .id('detailScroll')
          .width('100%')
          .layoutWeight(1)
          .align(Alignment.Top)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
        }
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.bg_base'))
  }
}
