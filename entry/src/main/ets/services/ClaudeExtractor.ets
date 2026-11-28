import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Suggestion } from '../model/Capture';
import { Extractor } from '../model/Extractor';
import { ClaudeResponse, parseAnswer } from './understanding/AnswerParser';
import { ExtractionError } from './understanding/ExtractionError';
import { buildUserText, SUGGESTION_SCHEMA, SYSTEM_PROMPT } from './understanding/ExtractionPrompt';

export { ExtractionError } from './understanding/ExtractionError';

const ENDPOINT: string = 'https://api.anthropic.com/v1/messages';
const API_VERSION: string = '2026-10-21';
const FALLBACK_BETA: string = 'server-side-fallback-2026-07-01';
const MODEL: string = 'claude-opus-5-5';

/**
 * Cloud stand-in for the model that is meant to run inside the OS later.
 * Only recognised text leaves the device, never the photo.
 */
export class ClaudeExtractor implements Extractor {
  /**
   * @param savedAt when the user saved the text; the reference for relative dates.
   * @param now the current time; decides whether the result is still actionable.
   */
  async extract(text: string, apiKey: string, savedAt: Date, now: Date): Promise<Suggestion> {
    if (apiKey.length === 0) {
      throw new ExtractionError('The demo setup is incomplete: no API key. Add it on the Demo setup screen.', false);
    }
    const body: string = this.buildBody(text, savedAt, now);
    let lastError: ExtractionError | undefined = undefined;
    for (let attempt = 0; attempt < 2; attempt++) {
      try {
        return await this.requestOnce(body, apiKey, now);
      } catch (e) {
        if (e instanceof ExtractionError) {
          lastError = e;
          if (!e.retryable) {
            break;
          }
        } else {
          const err = e as BusinessError;
          lastError = new ExtractionError(`Network error ${err.code}: ${err.message}`, true);
        }
      }
    }
    throw lastError as ExtractionError;
  }

  private buildBody(text: string, savedAt: Date, now: Date): string {
    const userText: string = buildUserText(text, savedAt, now);
    return '{"model":"' + MODEL + '","max_tokens":16000,' +
      '"output_config":{"effort":"low","format":{"type":"json_schema","schema":' + SUGGESTION_SCHEMA + '}},' +
      '"fallbacks":"default",' +
      '"system":' + JSON.stringify(SYSTEM_PROMPT) + ',' +
      '"messages":[{"role":"user","content":' + JSON.stringify(userText) + '}]}';
  }

  private async requestOnce(body: string, apiKey: string, now: Date): Promise<Suggestion> {
    const client: http.HttpRequest = http.createHttp();
    try {
      const header: Record<string, string> = {
        'content-type': 'application/json',
        'x-api-key': apiKey,
        'anthropic-version': API_VERSION,
        'anthropic-beta': FALLBACK_BETA
      };
      const response: http.HttpResponse = await client.request(ENDPOINT, {
        method: http.RequestMethod.POST,
        header: header,
        extraData: body,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 90000
      });
      const raw: string = response.result as string;
      const status: number = response.responseCode;
      if (status !== 200) {
        throw new ExtractionError(this.describeHttpFailure(status, raw), status === 429 || status >= 500);
      }
      return parseAnswer(raw, now);
    } finally {
      client.destroy();
    }
  }

  private describeHttpFailure(status: number, raw: string): string {
    let detail: string = '';
    try {
      const parsed = JSON.parse(raw) as ClaudeResponse;
      detail = parsed.error?.message ?? '';
    } catch (e) {
      detail = '';
    }
    if (status === 401) {
      return 'The demo setup is incomplete: the API key was rejected (401). Check it on the Demo setup screen.';
    }
    if (status === 429) {
      return 'The model is rate limited (429). Try again in a minute.';
    }
    return `Model request failed (${status}). ${detail}`.trim();
  }
}
