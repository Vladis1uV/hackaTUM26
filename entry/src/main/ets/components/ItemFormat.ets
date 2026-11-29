import { RecognitionSource } from '../model/Recognizer';
import { Capture, CaptureSource, Suggestion } from '../model/Capture';
import { Item } from '../model/Item';
import { GroupedPlans } from '../services/actions/Ranking';

/** 2026-12-12T20:00 as 2026-12-12 20:00; empty when the item has no date. */
export function itemWhen(start: string): string {
  return start.replace('T', ' ');
}

/** The capture an item came from, or undefined when it has none (demo data) or it is gone. */
export function itemCapture(item: Item, captures: Capture[]): Capture | undefined {
  if (item.captureId.length === 0) {
    return undefined;
  }
  return captures.find((c: Capture) => c.id === item.captureId);
}

/** The source of the capture an item came from, or undefined when it has none (demo data). */
export function itemSource(item: Item, captures: Capture[]): CaptureSource | undefined {
  const capture: Capture | undefined = itemCapture(item, captures);
  return capture === undefined ? undefined : capture.source;
}

/** Where the text of the item's capture came from, when it was an image; undefined otherwise. */
export function itemRecognitionSource(item: Item, captures: Capture[]): RecognitionSource | undefined {
  const capture: Capture | undefined = itemCapture(item, captures);
  return capture === undefined ? undefined : capture.recognitionSource;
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

/**
 * What a capture's detail screen says under "What it became":
 * - 'items': the night run made tasks or plans of it, open or already done;
 * - 'waiting': it was not looked at yet;
 * - 'retry': it could not be read and is tried again on the next run;
 * - 'nothing': a run looked at it and made nothing of it.
 */
export type CaptureOutcome = 'items' | 'waiting' | 'retry' | 'nothing';

/** Every task and plan that came from a capture, the open ones first. A finished one stays in the history. */
export function itemsOfCapture(captureId: string, items: Item[]): Item[] {
  if (captureId.length === 0) {
    return [];
  }
  const mine: Item[] = items.filter((item: Item) => item.captureId === captureId);
  return mine.filter((item: Item) => item.status === 'open').concat(mine.filter((item: Item) => item.status !== 'open'));
}

export function captureOutcome(capture: Capture, items: Item[]): CaptureOutcome {
  if (itemsOfCapture(capture.id, items).length > 0) {
    return 'items';
  }
  if (capture.status === 'new') {
    return 'waiting';
  }
  return capture.status === 'failed' ? 'retry' : 'nothing';
}

/** A copy of the items that shares nothing with the original, so one can change without the other. */
export function copyItems(items: Item[]): Item[] {
  return items.map((item: Item): Item => {
    const copy: Item = {
      id: item.id,
      captureId: item.captureId,
      type: item.type,
      group: item.group,
      title: item.title,
      detail: item.detail,
      start: item.start,
      importance: item.importance,
      adjust: item.adjust,
      runDay: item.runDay,
      shown: item.shown,
      snoozed: item.snoozed,
      status: item.status
    };
    if (item.demo !== undefined) {
      copy.demo = item.demo;
    }
    return copy;
  });
}
