import { localDateTimeToMillis, Suggestion, SUGGESTION_KINDS, SuggestionKind } from '../../model/Capture';
import { ExtractionError } from './ExtractionError';

export interface ClaudeContentBlock {
  type: string;
  text?: string;
}

export interface ClaudeError {
  type?: string;
  message?: string;
}

export interface ClaudeResponse {
  type?: string;
  stop_reason?: string;
  content?: ClaudeContentBlock[];
  error?: ClaudeError;
}

const TEXT_FIELDS: string[] = ['kind', 'title', 'start', 'end', 'location', 'summary', 'confidence'];
const CONFIDENCES: string[] = ['low', 'medium', 'high'];

/**
 * Turns the body of a successful Messages API response into a validated suggestion, or
 * throws an ExtractionError. Kept free of Kit imports so it runs in local unit tests.
 */
export function parseAnswer(raw: string, now: Date): Suggestion {
  let parsed: ClaudeResponse;
  try {
    parsed = JSON.parse(raw) as ClaudeResponse;
  } catch (e) {
    throw new ExtractionError('The model returned something that is not JSON.', true);
  }
  if (parsed === null || typeof parsed !== 'object') {
    throw new ExtractionError('The model returned something that is not JSON.', true);
  }
  if (parsed.stop_reason === 'refusal') {
    throw new ExtractionError('The model declined to analyse this text.', false);
  }
  if (parsed.stop_reason === 'max_tokens') {
    throw new ExtractionError('The model answer was cut off.', true);
  }
  const blocks: ClaudeContentBlock[] = Array.isArray(parsed.content) ? parsed.content : [];
  let text: string = '';
  for (let i = 0; i < blocks.length; i++) {
    if (blocks[i] !== null && blocks[i].type === 'text' && typeof blocks[i].text === 'string') {
      text = blocks[i].text as string;
      break;
    }
  }
  if (text.length === 0) {
    throw new ExtractionError('The model returned no answer.', true);
  }
  return readSuggestion(text, now);
}

/**
 * Reads the JSON answer the model wrote. An answer that does not match the schema is
 * rejected rather than filled with defaults, so a half-read answer never reaches the user.
 */
export function readSuggestion(text: string, now: Date): Suggestion {
  let value: Object | null;
  try {
    value = JSON.parse(text) as Object | null;
  } catch (e) {
    throw new ExtractionError('The model answer could not be read.', true);
  }
  if (value === null || typeof value !== 'object' || Array.isArray(value)) {
    throw new ExtractionError('The model answer could not be read.', true);
  }
  const fields: Record<string, Object> = value as Record<string, Object>;
  for (let i = 0; i < TEXT_FIELDS.length; i++) {
    if (typeof fields[TEXT_FIELDS[i]] !== 'string') {
      throw new ExtractionError('The model answer was incomplete.', true);
    }
  }
  if (typeof fields['actionable'] !== 'boolean') {
    throw new ExtractionError('The model answer was incomplete.', true);
  }
  if (!SUGGESTION_KINDS.includes(fields['kind'] as SuggestionKind) ||
    !CONFIDENCES.includes(fields['confidence'] as string)) {
    throw new ExtractionError('The model answer could not be read.', true);
  }
  const answer: Suggestion = {
    kind: fields['kind'] as SuggestionKind,
    title: fields['title'] as string,
    start: fields['start'] as string,
    end: fields['end'] as string,
    location: fields['location'] as string,
    summary: fields['summary'] as string,
    actionable: fields['actionable'] as boolean,
    confidence: fields['confidence'] as string
  };
  return sanitise(answer, now);
}

/**
 * The model can return a date that has the right shape but does not exist, or call a
 * past event actionable. Text without a clear kind is never actionable. Dates are checked as real local date-times here, so a
 * suggestion marked actionable can always be put into the calendar.
 */
function sanitise(suggestion: Suggestion, now: Date): Suggestion {
  const startMillis: number = localDateTimeToMillis(suggestion.start);
  const endMillis: number = localDateTimeToMillis(suggestion.end);
  const clean: Suggestion = {
    kind: suggestion.kind,
    title: suggestion.title.trim(),
    start: startMillis >= 0 ? suggestion.start : '',
    end: startMillis >= 0 && endMillis > startMillis ? suggestion.end : '',
    location: suggestion.location.trim(),
    summary: suggestion.summary.trim(),
    actionable: suggestion.actionable && suggestion.kind !== 'other' && startMillis > now.getTime(),
    confidence: suggestion.confidence
  };
  return clean;
}
