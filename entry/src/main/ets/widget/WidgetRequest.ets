/**
 * A widget button that opens the app (T-604): EntryAbility puts it into AppStorage under
 * WIDGET_REQUEST as "<action>|<suggestion id>|<time>", and the Home page carries it out.
 */
export const WIDGET_REQUEST: string = 'widgetRequest';

export type WidgetAction = 'calendar' | 'lookUp' | 'callBack';

const ACTIONS: string[] = ['calendar', 'lookUp', 'callBack'];

export interface WidgetCommand {
  action: WidgetAction;
  suggestionId: string;
}

/** The request a want's parameters carry, as stored text; '' when there is none. */
export function widgetRequestOf(parameters: Record<string, Object> | undefined, now: number): string {
  if (parameters === undefined || parameters === null) {
    return '';
  }
  const action: Object | undefined = parameters['widgetAction'];
  const id: Object | undefined = parameters['suggestionId'];
  if (typeof action !== 'string' || !ACTIONS.includes(action as string) || typeof id !== 'string') {
    return '';
  }
  return `${action as string}|${id as string}|${now}`;
}

/** The command of a stored request, or undefined. */
export function widgetCommandOf(request: string | undefined): WidgetCommand | undefined {
  if (request === undefined || request.length === 0) {
    return undefined;
  }
  const parts: string[] = request.split('|');
  if (parts.length < 2 || !ACTIONS.includes(parts[0])) {
    return undefined;
  }
  return { action: parts[0] as WidgetAction, suggestionId: parts[1] };
}
