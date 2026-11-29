/** The display typeface for titles, registered from `rawfile/fonts` when the app starts. Body text keeps the system font. */
export const FONT_DISPLAY: string = 'Unbounded';

/** Registers the display typeface. Until it is loaded, titles fall back to the system font. */
export function registerDisplayFont(uiContext: UIContext): void {
  uiContext.getFont().registerFont({ familyName: FONT_DISPLAY, familySrc: $rawfile('fonts/Unbounded.ttf') });
}

/**
 * The background of a screen: the base colour with three large, soft patches of light that
 * drift slowly and shift in hue. Purely decorative; it takes no touches. It is placed out of
 * the layout flow, so it goes in as the first child of a screen's root and lies under the rest.
 * Every screen has its own and is opaque, so a screen sliding in covers the one below it.
 */
@Component
export struct AmbientBackground {
  /** Goes from 0 to 1 and back for as long as the screen is shown. */
  @State private drift: number = 0;

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column()
        .width(420)
        .height(420)
        .radialGradient({
          center: [210, 210],
          radius: 210,
          colors: [[$r('app.color.glow_warm'), 0], [$r('app.color.glow_warm_end'), 1]]
        })
        .position({ x: -150, y: -120 })
        .translate({ x: this.drift * 70, y: this.drift * 40 })

      Column()
        .width(460)
        .height(460)
        .radialGradient({
          center: [230, 230],
          radius: 230,
          colors: [[$r('app.color.glow_lilac'), 0], [$r('app.color.glow_lilac_end'), 1]]
        })
        .position({ x: 110, y: 190 })
        .translate({ x: this.drift * -80, y: this.drift * 60 })

      Column()
        .width(400)
        .height(400)
        .radialGradient({
          center: [200, 200],
          radius: 200,
          colors: [[$r('app.color.glow_mint'), 0], [$r('app.color.glow_mint_end'), 1]]
        })
        .position({ x: -140, y: 470 })
        .translate({ x: this.drift * 90, y: this.drift * -50 })
    }
    .width('100%')
    .height('100%')
    .position({ x: 0, y: 0 })
    .backgroundColor($r('app.color.bg_base'))
    .hueRotate(this.drift * 28)
    .clip(true)
    .hitTestBehavior(HitTestMode.None)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    // Started once the screen is drawn; a change made before the first frame is not animated.
    .onAppear(() => {
      this.getUIContext().animateTo({
        duration: 9000,
        iterations: -1,
        playMode: PlayMode.Alternate,
        curve: Curve.EaseInOut
      }, () => {
        this.drift = 1;
      });
    })
  }
}

/** A band of light that sweeps across its parent again and again. The parent must clip. */
@Component
export struct Sheen {
  /** How far the band travels, in vp: a little more than the parent's width. */
  travel: number = 420;
  @State private x: number = -140;

  build() {
    Column()
      .width(90)
      .height('300%')
      .linearGradient({
        angle: 90,
        colors: [[$r('app.color.sheen_end'), 0], [$r('app.color.sheen'), 0.5], [$r('app.color.sheen_end'), 1]]
      })
      .rotate({ angle: 22 })
      .translate({ x: this.x })
      .hitTestBehavior(HitTestMode.None)
      .onAppear(() => {
        this.getUIContext().animateTo({ duration: 3600, iterations: -1, curve: Curve.EaseInOut }, () => {
          this.x = this.travel;
        });
      })
  }
}
