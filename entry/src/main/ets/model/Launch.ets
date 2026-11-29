/**
 * How a launch asks the UI to open a screen, for example when the user taps the digest
 * notification. The notification puts `OPEN_SCREEN_PARAM` on its want; `EntryAbility` turns
 * it into a request in AppStorage under `OPEN_SCREEN_REQUEST`, which the screens watch.
 */

/** The want parameter that names the screen to open. */
export const OPEN_SCREEN_PARAM: string = 'sleepingphone.openScreen';

/** The value of `OPEN_SCREEN_PARAM` for the Morning screen. */
export const OPEN_MORNING: string = 'morning';

/**
 * AppStorage key of the latest request, written "<screen>|<time in ms>" so that a second
 * tap on the same notification is a new value; '' or absent means none.
 */
export const OPEN_SCREEN_REQUEST: string = 'openScreenRequest';

/** The screens a launch may ask for. Anything else is ignored. */
const KNOWN_SCREENS: string[] = [OPEN_MORNING];

/** The screen a want's parameters ask for, or '' when they ask for none or for an unknown one. */
export function requestedScreen(parameters: Record<string, Object> | undefined): string {
  if (parameters === undefined || parameters === null) {
    return '';
  }
  const value: Object | undefined = parameters[OPEN_SCREEN_PARAM];
  return typeof value === 'string' && KNOWN_SCREENS.includes(value as string) ? value as string : '';
}

/** The screen named by a request value from AppStorage, or '' for none. */
export function screenOfRequest(request: string | undefined): string {
  if (request === undefined || request.length === 0) {
    return '';
  }
  const screen: string = request.split('|')[0];
  return KNOWN_SCREENS.includes(screen) ? screen : '';
}
