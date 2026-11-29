/**
 * The app's line icons, drawn on a 24 × 24 grid as SVG path commands. They are stroked, never
 * filled, so one colour is enough and they follow the theme.
 */
export const ICON_PHOTO: string =
  'M4 6.5A1.5 1.5 0 0 1 5.5 5h13A1.5 1.5 0 0 1 20 6.5v11a1.5 1.5 0 0 1-1.5 1.5h-13A1.5 1.5 0 0 1 4 17.5z' +
    'M4 16l4.5-4.5 3.5 3.5 2.5-2.5L20 16M15 9.5h.01';
export const ICON_SCREENSHOT: string =
  'M4 8V6a2 2 0 0 1 2-2h2M16 4h2a2 2 0 0 1 2 2v2M20 16v2a2 2 0 0 1-2 2h-2M8 20H6a2 2 0 0 1-2-2v-2M9 9h6v6H9z';
export const ICON_NOTE: string =
  'M6 4h9l4 4v11a1 1 0 0 1-1 1H6a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1zM9 11h6M9 14h6M9 17h3';
export const ICON_CALL: string =
  'M22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6 19.79 19.79 0 0 1-3.07-8.67' +
    'A2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72 12.84 12.84 0 0 0 .7 2.81 2 2 0 0 1-.45 2.11L8.09 9.91a16 16 0 0 0 6 6' +
    'l1.27-1.27a2 2 0 0 1 2.11-.45 12.84 12.84 0 0 0 2.81.7A2 2 0 0 1 22 16.92z';
export const ICON_MESSAGE: string =
  'M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-9l-4 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1z';
export const ICON_MOON: string = 'M20 14.5A8 8 0 0 1 9.5 4a8 8 0 1 0 10.5 10.5z';
export const ICON_CHECK: string = 'M5 12.5l4.5 4.5L19 7.5';
export const ICON_ALERT: string = 'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM12 8v5M12 16.5h.01';
export const ICON_SUN: string =
  'M12 7a5 5 0 1 0 0 10 5 5 0 0 0 0-10zM12 2v2M12 20v2M2 12h2M20 12h2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4' +
    'M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4';
export const ICON_CHEVRON: string = 'M9 6l6 6-6 6';
export const ICON_BACK: string = 'M15 6l-6 6 6 6';
export const ICON_CALENDAR: string =
  'M5 6h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1zM4 10h16M8 4v4M16 4v4';
export const ICON_LIST: string = 'M8 7h11M8 12h11M8 17h11M4.5 7h.01M4.5 12h.01M4.5 17h.01';
export const ICON_MINUS: string = 'M7 12h10';

/** One icon, `size` vp square, stroked in `color`. `strokeWidth` is in units of the 24 grid. */
@Builder
export function Icon(commands: string, size: number, color: ResourceColor, strokeWidth: number) {
  Shape() {
    Path()
      .commands(commands)
  }
  .viewPort({ x: 0, y: 0, width: '24px', height: '24px' })
  .width(size)
  .height(size)
  .fill(Color.Transparent)
  .stroke(color)
  // In px like the path itself, so the view port scales both together.
  .strokeWidth(`${strokeWidth}px`)
  .strokeLineCap(LineCapStyle.Round)
  .strokeLineJoin(LineJoinStyle.Round)
}
