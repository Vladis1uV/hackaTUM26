import { FONT_DISPLAY } from './Ambient';
import { CaptureSource } from '../model/Capture';
import { CaptureState } from './FeedFormat';
import {
  Icon,
  ICON_ALERT,
  ICON_BACK,
  ICON_CALL,
  ICON_CHECK,
  ICON_MESSAGE,
  ICON_MOON,
  ICON_NOTE,
  ICON_PHOTO,
  ICON_SCREENSHOT
} from './Icon';

/** The icon of where a capture came from. */
export function sourceIcon(source: CaptureSource): string {
  switch (source) {
    case 'photo':
      return ICON_PHOTO;
    case 'screenshot':
      return ICON_SCREENSHOT;
    case 'note':
      return ICON_NOTE;
    case 'call':
      return ICON_CALL;
    case 'message':
      return ICON_MESSAGE;
  }
}

/** The label for where a capture came from. Every source has its own; none falls back to "note". */
export function sourceLabel(source: CaptureSource): Resource {
  switch (source) {
    case 'photo':
      return $r('app.string.source_photo');
    case 'screenshot':
      return $r('app.string.source_screenshot');
    case 'note':
      return $r('app.string.source_note');
    case 'call':
      return $r('app.string.source_call');
    case 'message':
      return $r('app.string.source_message');
  }
}

/** A 44 vp tile with the source's icon. A photo's tile is a small picture-like gradient. */
@Builder
export function SourceIcon(source: CaptureSource) {
  if (source === 'photo') {
    Column() {
      Icon(sourceIcon(source), 20, $r('app.color.on_night'), 1.75)
    }
    .width(44)
    .height(44)
    .justifyContent(FlexAlign.Center)
    .borderRadius(12)
    .linearGradient({
      angle: 135,
      colors: [[$r('app.color.photo_tile_start'), 0], [$r('app.color.photo_tile_end'), 1]]
    })
  } else {
    Column() {
      Icon(sourceIcon(source), 20, $r('app.color.text_secondary'), 1.75)
    }
    .width(44)
    .height(44)
    .justifyContent(FlexAlign.Center)
    .borderRadius(12)
    .backgroundColor($r('app.color.bg_field'))
  }
}

function stateIcon(state: CaptureState): string {
  if (state === 'waiting') {
    return ICON_MOON;
  }
  return state === 'failed' ? ICON_ALERT : ICON_CHECK;
}

export function stateLabel(state: CaptureState): Resource {
  if (state === 'waiting') {
    return $r('app.string.state_waiting');
  }
  return state === 'failed' ? $r('app.string.state_failed') : $r('app.string.state_understood');
}

export function stateColor(state: CaptureState): Resource {
  if (state === 'waiting') {
    return $r('app.color.text_secondary');
  }
  return state === 'failed' ? $r('app.color.state_failed') : $r('app.color.state_understood');
}

/** A capture's state as a small icon and a caption: waiting, understood, could not be read. */
@Builder
export function StateIndicator(state: CaptureState) {
  Row({ space: 4 }) {
    Icon(stateIcon(state), 14, stateColor(state), 2)
    Text(stateLabel(state))
      .fontSize(12)
      .lineHeight(16)
      .fontColor(stateColor(state))
  }
}

/** The round Back button of a screen's top row. */
@Builder
export function BackButton(onBack: () => void) {
  Button({ type: ButtonType.Circle }) {
    Icon(ICON_BACK, 24, $r('app.color.text_primary'), 1.75)
  }
  .id('back')
  .width(44)
  .height(44)
  .backgroundColor(Color.Transparent)
  .accessibilityText($r('app.string.back'))
  .onClick(() => onBack())
}

/** A screen's top row: Back and the screen's title. */
@Builder
export function ScreenHeader(title: ResourceStr, onBack: () => void) {
  Row({ space: 4 }) {
    BackButton(onBack)
    Text(title)
      .id('screenTitle')
      .fontFamily(FONT_DISPLAY)
      .fontSize(20)
      .lineHeight(26)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('app.color.text_primary'))
      .maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
      .layoutWeight(1)
  }
  .width('100%')
  .height(48)
  .padding({ left: 4, right: 16 })
}

/** A screen with nothing in it: a quiet icon, one line that says so, and one line of help. */
@Builder
export function EmptyState(icon: string, title: ResourceStr, text: ResourceStr) {
  Column({ space: 8 }) {
    Column() {
      Icon(icon, 28, $r('app.color.text_secondary'), 1.5)
    }
    .width(64)
    .height(64)
    .justifyContent(FlexAlign.Center)
    .borderRadius(32)
    .backgroundColor($r('app.color.bg_field'))
    .margin({ bottom: 8 })

    Text(title)
      .fontSize(20)
      .fontFamily(FONT_DISPLAY)
      .lineHeight(26)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('app.color.text_primary'))
      .textAlign(TextAlign.Center)
    Text(text)
      .fontSize(14)
      .lineHeight(20)
      .fontColor($r('app.color.text_secondary'))
      .textAlign(TextAlign.Center)
  }
  .width('100%')
  .padding({ left: 32, right: 32 })
}

/**
 * A short message at the bottom of the screen that goes away by itself. `onUndo` is shown as
 * a button when `canUndo` is true.
 */
@Builder
export function Toast(text: ResourceStr, canUndo: boolean, onUndo: () => void) {
  Row({ space: 8 }) {
    Text(text)
      .fontSize(14)
      .lineHeight(20)
      .fontColor($r('app.color.bg_base'))
      .padding({ top: 12, bottom: 12 })
      .layoutWeight(1)
    if (canUndo) {
      Button($r('app.string.undo'))
        .id('toastUndo')
        .height(44)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.bg_base'))
        .backgroundColor(Color.Transparent)
        .onClick(() => onUndo())
    }
  }
  .id('toast')
  .constraintSize({ minHeight: 48 })
  .padding({ left: 16, right: canUndo ? 4 : 16 })
  .margin({ left: 16, right: 16, bottom: 24 })
  .borderRadius(16)
  .backgroundColor($r('app.color.text_primary'))
  .shadow({ radius: 40, color: $r('app.color.shadow_2'), offsetY: 16 })
  .transition(TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: 16 })).animation({ duration: 200 }))
}
