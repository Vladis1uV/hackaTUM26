import { Capture } from '../../model/Capture';
import { CallRecord } from '../../model/Calls';
import { HistoryText } from '../../model/History';
import { NightCapture, NightRequest } from '../../model/Night';
import { capHistory, historyBefore } from '../../data/HistoryRules';
import { localDateTime } from '../understanding/NightPrompt';
import { stats } from './CallRules';

/** What one night run sends (T-603), without Kit imports so it is unit-tested. */

/** A call counts as "the day's" when it came in within this time before the run. */
export const DAY_CALL_WINDOW_MS: number = 24 * 60 * 60 * 1000;

export interface NightPlan {
  request: NightRequest;
  /** The ids marked as sent after a successful run. */
  sentIds: string[];
}

/**
 * The day: read captures and calls of the last 24 hours that were not sent before. The history:
 * the other read captures and the stored month of the last 30 days, capped, and the caller
 * stats of the calls that are not the day's.
 */
export function planNight(captures: Capture[], calls: CallRecord[], stored: HistoryText[], sent: string[],
  now: number): NightPlan {
  const already: Set<string> = new Set<string>(sent);
  const dayCaptures: Capture[] = captures.filter((c: Capture) =>
    c.status === 'read' && c.text.trim().length > 0 && !already.has(c.id));
  const dayCalls: CallRecord[] = calls.filter((c: CallRecord) =>
    c.direction === 'in' && c.time > now - DAY_CALL_WINDOW_MS && !already.has(c.id));
  const dayIds: Set<string> = new Set<string>(dayCaptures.map((c: Capture) => c.id).concat(
    dayCalls.map((c: CallRecord) => c.id)));
  const earlierCaptures: Capture[] = captures.filter((c: Capture) => !dayIds.has(c.id));
  const earlierCalls: CallRecord[] = calls.filter((c: CallRecord) => !dayIds.has(c.id));
  const request: NightRequest = {
    now: localDateTime(now),
    day: {
      captures: dayCaptures.map((c: Capture): NightCapture => {
        return { id: c.id, source: c.source, savedAt: localDateTime(c.createdAt), text: c.text };
      }),
      calls: dayCalls
    },
    history: {
      texts: capHistory(historyBefore(earlierCaptures, stored, now)),
      callers: stats(earlierCalls)
    }
  };
  return { request: request, sentIds: Array.from(dayIds) };
}

/** True when there is nothing new to judge, so the model is not called. */
export function isEmptyNight(plan: NightPlan): boolean {
  return plan.request.day.captures.length === 0 && plan.request.day.calls.length === 0;
}
