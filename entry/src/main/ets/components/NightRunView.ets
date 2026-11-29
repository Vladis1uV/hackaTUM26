import { FONT_DISPLAY } from './Ambient';
import { SimulatedChipOnNight } from './Chips';
import { Icon, ICON_MOON } from './Icon';
import { imagesGoToCloud } from './BuildKind';

/** A point of light on the night gradient. */
interface Star {
  x: number;
  y: number;
  size: number;
  opacity: number;
}

const STARS: Star[] = [
  { x: 48, y: 120, size: 2, opacity: 0.7 },
  { x: 300, y: 96, size: 3, opacity: 0.5 },
  { x: 252, y: 188, size: 2, opacity: 0.6 },
  { x: 84, y: 236, size: 2, opacity: 0.4 },
  { x: 316, y: 280, size: 2, opacity: 0.5 },
  { x: 36, y: 348, size: 3, opacity: 0.35 }
];

const TRACK_WIDTH: number = 200;
const BAR_WIDTH: number = 72;

/**
 * The whole screen while the simulated night run works. The run is one request, so the bar
 * only shows that something is happening, not how far it is.
 */
@Component
export struct NightRunView {
  @State private barX: number = -BAR_WIDTH;
  /** Goes from 0 to 1 and back: the stars twinkle and the glow behind the moon breathes with it. */
  @State private pulse: number = 0;

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      ForEach(STARS, (star: Star, index: number) => {
        Circle()
          .width(star.size)
          .height(star.size)
          .fill($r('app.color.on_night'))
          // Every other star brightens while its neighbours dim.
          .opacity(star.opacity * (index % 2 === 0 ? 0.35 + this.pulse : 1.35 - this.pulse))
          .position({ x: star.x, y: star.y })
      }, (star: Star) => `${star.x}-${star.y}`)

      Column() {
        SimulatedChipOnNight()
        Blank()
        Column({ space: 12 }) {
          Stack() {
            Column()
              .width(200)
              .height(200)
              .radialGradient({
                center: [100, 100],
                radius: 100,
                colors: [[$r('app.color.moon_glow'), 0], [$r('app.color.moon_glow_end'), 1]]
              })
              .scale({ x: 0.85 + this.pulse * 0.3, y: 0.85 + this.pulse * 0.3 })
            Icon(ICON_MOON, 64, $r('app.color.on_night'), 1.25)
          }
          .height(96)
          Text($r('app.string.night_title'))
          .fontFamily(FONT_DISPLAY)
            .fontSize(28)
            .lineHeight(34)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.on_night'))
            .margin({ top: 12 })
          Text($r('app.string.night_subtitle'))
            .fontSize(14)
            .lineHeight(20)
            .fontColor($r('app.color.on_night_soft'))
          Stack({ alignContent: Alignment.Start }) {
            Row()
              .width(BAR_WIDTH)
              .height(4)
              .borderRadius(2)
              .backgroundColor($r('app.color.on_night'))
              .translate({ x: this.barX })
          }
          .width(TRACK_WIDTH)
          .height(4)
          .borderRadius(2)
          .backgroundColor($r('app.color.on_night_track'))
          .clip(true)
          .margin({ top: 12 })
          Text(imagesGoToCloud() ? $r('app.string.night_disclosure_emulator') : $r('app.string.night_disclosure'))
            .id('nightDisclosure')
            .fontSize(12)
            .lineHeight(16)
            .fontColor($r('app.color.on_night_soft'))
            .textAlign(TextAlign.Center)
        }
        .padding({ left: 32, right: 32 })
        Blank()
        Blank()
      }
      .width('100%')
      .height('100%')
      .padding({ top: 12 })
    }
    .id('nightRun')
    // Started once the screen is drawn; a change made before the first frame is not animated.
    .onAppear(() => {
      this.getUIContext().animateTo({ duration: 1400, iterations: -1, curve: Curve.EaseInOut }, () => {
        this.barX = TRACK_WIDTH;
      });
      this.getUIContext().animateTo({
        duration: 2200,
        iterations: -1,
        playMode: PlayMode.Alternate,
        curve: Curve.EaseInOut
      }, () => {
        this.pulse = 1;
      });
    })
    .width('100%')
    .height('100%')
    .linearGradient({
      angle: 180,
      colors: [[$r('app.color.night_top'), 0], [$r('app.color.night_mid'), 0.62], [$r('app.color.night_bottom'), 1]]
    })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    // Taps must not reach the screen underneath while the run works.
    .onClick(() => {
    })
  }
}
