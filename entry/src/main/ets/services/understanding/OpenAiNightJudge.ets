import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { NightRequest } from '../../model/Night';
import { NightAnswer, readNightAnswer } from './NightAnswer';
import { buildNightBody } from './NightPrompt';
import { withOneRetry } from './OneRetry';
import {
  describeNetworkFailure,
  describeOpenAiFailure,
  hasAuthorizationErrorHeader,
  missingKeyError,
  OPENAI_ENDPOINT,
  openAiHeaders
} from './OpenAiProtocol';

/**
 * Judges one night in a single OpenAI call (T-603): the day's captures and calls against the
 * person's last 30 days. It stands in for a small model inside the OS. Throws an
 * ExtractionError whose message can be shown.
 */
export class OpenAiNightJudge {
  async judge(request: NightRequest, apiKey: string, runDay: string,
    makeId: (sourceId: string) => string): Promise<NightAnswer> {
    if (apiKey.trim().length === 0) {
      throw missingKeyError();
    }
    const body: string = buildNightBody(request);
    const raw: string = await withOneRetry<string>(() => this.requestOnce(body, apiKey));
    return readNightAnswer(raw, request, runDay, makeId);
  }

  private async requestOnce(body: string, apiKey: string): Promise<string> {
    const client: http.HttpRequest = http.createHttp();
    let response: http.HttpResponse;
    try {
      response = await client.request(OPENAI_ENDPOINT, {
        method: http.RequestMethod.POST,
        header: openAiHeaders(apiKey),
        extraData: body,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 120000
      });
    } catch (e) {
      throw describeNetworkFailure((e as BusinessError).code);
    } finally {
      client.destroy();
    }
    const raw: string = response.result as string;
    if (response.responseCode !== 200) {
      throw describeOpenAiFailure(response.responseCode, raw, hasAuthorizationErrorHeader(response.header));
    }
    return raw;
  }
}
