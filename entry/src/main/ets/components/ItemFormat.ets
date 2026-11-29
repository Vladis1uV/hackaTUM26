import { Capture, CaptureSource, Suggestion } from '../model/Capture';
import { Item, PlanGroup } from '../model/Item';

/** The lists of the Morning screen, in the shape `morningLists` (T-206) returns. */
export interface MorningLists {
  fromLastNight: Item[];
  earlier: Item[];
}

/** One plan group with its open plans, in the shape `plansByGroup` (T-206) returns. */
export interface GroupedPlans {
  group: PlanGroup;
  plans: Item[];
}

/** 2026-12-12T20:00 as 2026-12-12 20:00; empty when the item has no date. */
export function itemWhen(start: string): string {
  return start.replace('T', ' ');
}

/** The source of the capture an item came from, or undefined when it has none (demo data). */
export function itemSource(item: Item, captures: Capture[]): CaptureSource | undefined {
  if (item.captureId.length === 0) {
    return undefined;
  }
  const capture: Capture | undefined = captures.find((c: Capture) => c.id === item.captureId);
  return capture === undefined ? undefined : capture.source;
}

/**
 * The item in the shape `CalendarService.addEvent` takes. Only title, detail and start
 * are known; the event gets the calendar service's default length and reminder.
 */
export function itemAsSuggestion(item: Item): Suggestion {
  return {
    kind: item.type === 'plan' ? 'event' : 'note',
    title: item.title,
    start: item.start,
    end: '',
    location: '',
    summary: item.detail,
    actionable: item.start.length > 0,
    confidence: 'high'
  };
}

/** How many plans the groups hold together. */
export function planCount(groups: GroupedPlans[]): number {
  let count: number = 0;
  groups.forEach((g: GroupedPlans) => {
    count += g.plans.length;
  });
  return count;
}
