import { Suggestion } from '../../model/Capture';
import { readSuggestion } from './AnswerParser';
import { ExtractionError } from './ExtractionError';
import { buildUserText, SUGGESTION_SCHEMA, SYSTEM_PROMPT } from './ExtractionPrompt';

/**
 * Request and answer of the OpenAI Responses API, kept free of Kit imports so both can be
 * unit-tested without a network call. Shapes follow
 * https://developers.openai.com/api/docs/guides/structured-outputs
 */

export const OPENAI_ENDPOINT: string = 'https://api.openai.com/v1/responses';
/** Lowest-cost current model with Structured Outputs; see report T-106. */
export const OPENAI_MODEL: string = 'gpt-6-luna';
const REASONING_EFFORT: string = 'low';
// Reasoning tokens count against this limit too; the answer itself is a few hundred tokens.
const MAX_OUTPUT_TOKENS: number = 4000;
// A 429 with one of these is a billing or quota limit, which a retry cannot lift
// (https://developers.openai.com/api/docs/guides/error-codes).
const QUOTA_CODES: string[] = ['credit_balance_exhausted', 'organization_spend_limit_exceeded',
  'project_spend_limit_exceeded', 'organization_usage_limit_exceeded'];
const QUOTA_TYPE: string = 'insufficient_quota';
/** BusinessError code of `http.request` for "Operation timeout" (@ohos.net.http). */
export const HTTP_TIMEOUT_CODE: number = 2300028;

export interface OpenAiContent {
  type: string;
  text?: string;
  refusal?: string;
}

export interface OpenAiOutputItem {
  type: string;
  content?: OpenAiContent[];
}

export interface OpenAiIncompleteDetails {
  reason?: string;
}

export interface OpenAiError {
  message?: string;
  type?: string;
  code?: string;
}

export interface OpenAiResponse {
  status?: string;
  output?: OpenAiOutputItem[];
  incomplete_details?: OpenAiIncompleteDetails | null;
  error?: OpenAiError | null;
}

/**
 * The request body. Only the saved text and the two dates go out; `store: false` asks
 * OpenAI not to keep the response for later retrieval.
 */
export function buildOpenAiBody(text: string, savedAt: Date, now: Date): string {
  const userText: string = buildUserText(text, savedAt, now);
  return '{"model":"' + OPENAI_MODEL + '",' +
    '"input":[{"role":"system","content":' + JSON.stringify(SYSTEM_PROMPT) + '},' +
    '{"role":"user","content":' + JSON.stringify(userText) + '}],' +
    '"text":{"format":{"type":"json_schema","name":"suggestion","schema":' + SUGGESTION_SCHEMA + ',"strict":true}},' +
    '"reasoning":{"effort":"' + REASONING_EFFORT + '"},' +
    '"max_output_tokens":' + MAX_OUTPUT_TOKENS + ',' +
    '"store":false}';
}

export function openAiHeaders(apiKey: string): Record<string, string> {
  const header: Record<string, string> = {
    'content-type': 'application/json',
    'authorization': 'Bearer ' + apiKey.trim()
  };
  return header;
}

export function missingKeyError(): ExtractionError {
  return new ExtractionError('The demo setup is incomplete: no OpenAI API key. Add it on the Demo setup screen.',
    false);
}

/** Turns the body of a 200 response into a validated suggestion, or throws. */
export function parseOpenAiAnswer(raw: string, now: Date): Suggestion {
  return readSuggestion(readOpenAiOutputText(raw), now);
}

/**
 * The answer text of a 200 response, or an ExtractionError: a refusal, a cut-off or
 * unfinished response and a response without text never get past this point.
 */
export function readOpenAiOutputText(raw: string): string {
  let parsed: OpenAiResponse;
  try {
    parsed = JSON.parse(raw) as OpenAiResponse;
  } catch (e) {
    throw new ExtractionError('The model returned something that is not JSON.', true);
  }
  if (parsed === null || typeof parsed !== 'object') {
    throw new ExtractionError('The model returned something that is not JSON.', true);
  }
  const contents: OpenAiContent[] = messageContents(parsed);
  for (let i = 0; i < contents.length; i++) {
    if (contents[i].type === 'refusal') {
      throw new ExtractionError('The model declined to analyse this text.', false);
    }
  }
  if (parsed.status === 'incomplete') {
    const reason: string = parsed.incomplete_details?.reason ?? '';
    if (reason === 'content_filter') {
      throw new ExtractionError('The model declined to analyse this text.', false);
    }
    throw new ExtractionError('The model answer was cut off.', true);
  }
  if (parsed.status === 'failed') {
    const detail: string = parsed.error?.message ?? '';
    throw new ExtractionError(`The model could not answer. ${detail}`.trim(), true);
  }
  // Only a finished response is trusted: a cancelled or still running one, or one without a
  // status, can carry text that looks complete.
  if (parsed.status !== 'completed') {
    throw new ExtractionError('The model answer was not finished.', true);
  }
  let text: string = '';
  for (let i = 0; i < contents.length; i++) {
    if (contents[i].type === 'output_text' && typeof contents[i].text === 'string') {
      text = contents[i].text as string;
      break;
    }
  }
  if (text.length === 0) {
    throw new ExtractionError('The model returned no answer.', true);
  }
  return text;
}

/** The content items of every message in `output`; reasoning and other items are skipped. */
function messageContents(response: OpenAiResponse): OpenAiContent[] {
  const result: OpenAiContent[] = [];
  const items: OpenAiOutputItem[] = Array.isArray(response.output) ? response.output : [];
  for (let i = 0; i < items.length; i++) {
    const item: OpenAiOutputItem = items[i];
    if (item === null || item.type !== 'message' || !Array.isArray(item.content)) {
      continue;
    }
    const content: OpenAiContent[] = item.content as OpenAiContent[];
    for (let j = 0; j < content.length; j++) {
      if (content[j] !== null) {
        result.push(content[j]);
      }
    }
  }
  return result;
}

/**
 * True when the response headers carry `x-openai-authorization-error`. Seen on the phone
 * (report T-005) with a 400 for a key that pasting had changed; not in OpenAI's error guide.
 */
export function hasAuthorizationErrorHeader(header: Object | undefined | null): boolean {
  if (header === undefined || header === null || typeof header !== 'object') {
    return false;
  }
  const keys: string[] = Object.keys(header);
  for (let i = 0; i < keys.length; i++) {
    if (keys[i].toLowerCase() === 'x-openai-authorization-error') {
      return true;
    }
  }
  return false;
}

/**
 * The error for a non-200 answer. Retryable only when trying again can help.
 * `authorizationError` is hasAuthorizationErrorHeader() of the response.
 */
export function describeOpenAiFailure(status: number, raw: string, authorizationError: boolean = false): ExtractionError {
  if (status === 400 && authorizationError) {
    return new ExtractionError('The demo setup is incomplete: the OpenAI API key is malformed. ' +
      'Check it on the Demo setup screen.', false);
  }
  if (status === 401) {
    return new ExtractionError('The demo setup is incomplete: the OpenAI API key was rejected (401). ' +
      'Check it on the Demo setup screen.', false);
  }
  const error: OpenAiError = errorOf(raw);
  if (status === 429) {
    if (QUOTA_CODES.includes(error.code ?? '') || error.type === QUOTA_TYPE) {
      return new ExtractionError('The OpenAI account behind the key has no credit or quota left (429). ' +
        'Trying again will not help until its billing is fixed.', false);
    }
    return new ExtractionError('The model is rate limited (429). Try again later.', true);
  }
  if (status >= 500) {
    return new ExtractionError(`The model service had an error (${status}). Try again later.`, true);
  }
  return new ExtractionError(`Model request failed (${status}). ${error.message ?? ''}`.trim(), false);
}

/** The `error` object of a failure body, or an empty one when the body has none. */
function errorOf(raw: string): OpenAiError {
  const empty: OpenAiError = {};
  try {
    const parsed: OpenAiResponse = JSON.parse(raw) as OpenAiResponse;
    if (parsed !== null && typeof parsed === 'object' && parsed.error !== undefined && parsed.error !== null) {
      return parsed.error;
    }
  } catch (e) {
    return empty;
  }
  return empty;
}

/** The error for a request that got no HTTP answer at all. */
export function describeNetworkFailure(code: number): ExtractionError {
  if (code === HTTP_TIMEOUT_CODE) {
    return new ExtractionError('The model did not answer in time. Try again later.', true);
  }
  return new ExtractionError(`Could not reach the model (network error ${code}). Check the internet connection.`,
    true);
}
