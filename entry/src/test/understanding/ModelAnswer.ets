import { ClaudeContentBlock, ClaudeResponse } from '../../main/ets/services/understanding/AnswerParser';

/** The JSON object the model is asked to write, with every schema field. */
export interface AnswerFields {
  kind: string;
  title: string;
  start: string;
  end: string;
  location: string;
  summary: string;
  actionable: boolean;
  confidence: string;
}

export function answerFields(start: string, actionable: boolean): AnswerFields {
  const fields: AnswerFields = {
    kind: 'event',
    title: 'Concert',
    start: start,
    end: '',
    location: 'Old Tram Depot',
    summary: 'You saved a concert poster.',
    actionable: actionable,
    confidence: 'high'
  };
  return fields;
}

/** Wraps answer text the way a Messages API response body carries it. */
export function responseWithText(text: string, stopReason: string): string {
  const block: ClaudeContentBlock = { type: 'text', text: text };
  const response: ClaudeResponse = { type: 'message', stop_reason: stopReason, content: [block] };
  return JSON.stringify(response);
}

export function responseWithAnswer(fields: AnswerFields): string {
  return responseWithText(JSON.stringify(fields), 'end_turn');
}

/** Midday on a local day given as YYYY-MM-DD. */
export function middayOf(day: string): Date {
  return new Date(Number.parseInt(day.substring(0, 4)), Number.parseInt(day.substring(5, 7)) - 1,
    Number.parseInt(day.substring(8, 10)), 12, 0);
}
