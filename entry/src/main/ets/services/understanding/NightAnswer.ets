import { CallRecord } from '../../model/Calls';
import { isLocalDateTime, localDateTimeToMillis } from '../../model/Capture';
import { NightCapture, NightRequest, Suggestion } from '../../model/Night';
import { ExtractionError } from './ExtractionError';
import { readOpenAiOutputText } from './OpenAiProtocol';

/**
 * Reads the night answer (T-603) without Kit imports. One bad suggestion is dropped and counted,
 * never the whole answer: an unknown `source_id`, a bad date or an `unusual` outside 0..1. A URL
 * in `search_query` drops only the query. A call suggestion takes its number and name from the
 * call record, never from the model, and has no date.
 */

interface AnswerItem {
  source_id: string;
  title: string;
  why: string;
  unusual: number;
  start: string;
  end: string;
  place: string;
  search_query: string;
}

interface AnswerLabel {
  source_id: string;
  label: string;
}

interface Answer {
  suggestions: AnswerItem[];
  labels?: AnswerLabel[];
}

/** A short name for one of the day's images, for the Home list. */
export interface CaptureLabel {
  captureId: string;
  label: string;
}

export interface NightAnswer {
  suggestions: Suggestion[];
  /** A label for each of the day's images the model named; unknown ids are left out. */
  labels: CaptureLabel[];
  /** Suggestions left out because a field broke a rule. */
  dropped: number;
}

const URL_LIKE: RegExp = new RegExp('(https?://|www\\.|\\.[a-z]{2,6}/)', 'i');

function isText(value: string): boolean {
  return typeof value === 'string';
}

/** '' or a real local date-time. */
function usableDate(value: string): boolean {
  return value === '' || (isLocalDateTime(value) && localDateTimeToMillis(value) >= 0);
}

/**
 * True when a dated event is already over: its end has passed, or, without an end, its start
 * is more than two hours ago. An event that started but runs on is not over.
 */
function isOver(start: string, end: string, nowMillis: number): boolean {
  if (start.length === 0 || nowMillis <= 0) {
    return false;
  }
  const endMillis: number = end.length > 0 ? localDateTimeToMillis(end) : -1;
  if (endMillis > 0) {
    return endMillis < nowMillis;
  }
  return localDateTimeToMillis(start) < nowMillis - 2 * 60 * 60 * 1000;
}

function demoOf(sourceId: string, calls: CallRecord[]): boolean {
  const call: CallRecord | undefined = calls.find((c: CallRecord) => c.id === sourceId);
  return call !== undefined && call.demo;
}

/**
 * The suggestions of a 200 response for `request`. Throws an ExtractionError when the answer is
 * not the schema at all (or was refused or cut off), so the run stores nothing.
 */
export function readNightAnswer(raw: string, request: NightRequest, runDay: string,
  makeId: (sourceId: string) => string): NightAnswer {
  let answer: Answer;
  try {
    answer = JSON.parse(readOpenAiOutputText(raw)) as Answer;
  } catch (e) {
    if (e instanceof ExtractionError) {
      throw e;
    }
    throw new ExtractionError('The model answer could not be read.', true);
  }
  if (answer === null || typeof answer !== 'object' || !Array.isArray(answer.suggestions)) {
    throw new ExtractionError('The model answer could not be read.', true);
  }
  // An event that is already over is no use to the person: such a suggestion is dropped.
  const nowMillis: number = localDateTimeToMillis(request.now);
  const captures: NightCapture[] = request.day.captures;
  const calls: CallRecord[] = request.day.calls;
  const suggestions: Suggestion[] = [];
  const seen: Set<string> = new Set<string>();
  let dropped: number = 0;
  for (const item of answer.suggestions) {
    const fieldsOk: boolean = item !== null && typeof item === 'object' && isText(item.source_id) &&
      isText(item.title) && item.title.trim().length > 0 && isText(item.why) && isText(item.start) &&
      isText(item.end) && isText(item.place) && isText(item.search_query) &&
      typeof item.unusual === 'number' && Number.isFinite(item.unusual) && item.unusual >= 0 && item.unusual <= 1;
    const capture: NightCapture | undefined = fieldsOk ? captures.find((c: NightCapture) => c.id === item.source_id) :
      undefined;
    const call: CallRecord | undefined = fieldsOk ? calls.find((c: CallRecord) => c.id === item.source_id) : undefined;
    if (!fieldsOk || (capture === undefined && call === undefined) || seen.has(item.source_id) ||
      !usableDate(item.start) || !usableDate(item.end) ||
      // Call back is only for a call that was missed or rejected.
      (call !== undefined && call.state === 'answered') ||
      (call === undefined && isOver(item.start, item.end, nowMillis))) {
      dropped++;
      continue;
    }
    seen.add(item.source_id);
    const query: string = URL_LIKE.test(item.search_query) ? '' : item.search_query.trim();
    suggestions.push({
      id: makeId(item.source_id),
      sourceId: item.source_id,
      source: call !== undefined ? 'call' : (capture as NightCapture).source,
      title: item.title.trim(),
      why: item.why.trim(),
      unusual: item.unusual,
      // A call gives "Call back", never "Add to calendar": its date is the call's own time.
      start: call !== undefined ? '' : item.start,
      end: call !== undefined || item.start.length === 0 ? '' : item.end,
      place: item.place.trim(),
      searchQuery: call !== undefined ? '' : query,
      callNumber: call !== undefined ? call.number : '',
      callName: call !== undefined ? call.name : '',
      runDay: runDay,
      status: 'open',
      demo: demoOf(item.source_id, calls)
    });
  }
  const labels: CaptureLabel[] = [];
  for (const entry of (Array.isArray(answer.labels) ? answer.labels : [])) {
    if (entry !== null && typeof entry === 'object' && typeof entry.label === 'string' &&
      entry.label.trim().length > 0 && captures.some((c: NightCapture) => c.id === entry.source_id)) {
      labels.push({ captureId: entry.source_id, label: entry.label.trim().substring(0, 80) });
    }
  }
  return { suggestions: suggestions, labels: labels, dropped: dropped };
}
