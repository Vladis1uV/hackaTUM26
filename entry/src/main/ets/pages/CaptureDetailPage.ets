import { AmbientBackground } from '../components/Ambient';
import { Capture } from '../model/Capture';
import { captureState, shortDayTime } from '../components/FeedFormat';
import { RecognitionChip } from '../components/Chips';
import { Icon, ICON_ALERT } from '../components/Icon';
import { ScreenHeader, sourceIcon, sourceLabel, StateIndicator } from '../components/Parts';

/** One saved image: the original, its state, and the text the phone read from it. */
@Component
export struct CaptureDetailPage {
  @Consume('inbox') captures: Capture[];
  /** The app's navigation stack. */
  pages: NavPathStack | undefined = undefined;
  captureId: string = '';
  /** True when the picture could not be loaded (moved, deleted, no longer readable); the placeholder is shown. */
  @State imageFailed: boolean = false;

  private capture(): Capture | undefined {
    return this.captures.find((c: Capture) => c.id === this.captureId);
  }

  /**
   * The picture itself when the capture has one that can still be loaded: the gallery asset on
   * the system build. Otherwise a placeholder that says
   * what it was (an older capture without a picture, or a picture that is gone).
   */
  @Builder
  original(capture: Capture) {
    if (capture.imageUri !== undefined && capture.imageUri.length > 0 && !this.imageFailed) {
      // The whole image, scaled to fit: a screenshot is tall, and cropping it hid most of it.
      Image(capture.imageUri)
        .id('detailImage')
        .objectFit(ImageFit.Contain)
        .width('100%')
        .height(440)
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
      this.original(capture)

      Row({ space: 8 }) {
        StateIndicator(captureState(capture))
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
          Text($r('app.string.detail_read'))
            .fontSize(12)
            .lineHeight(16)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_secondary'))
          RecognitionChip(capture.recognitionSource)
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
