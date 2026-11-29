import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { NightInput, NightRanker, NightResult } from '../../model/Item';
import { readNightResult, buildNightBody } from './NightProtocol';
import { withOneRetry } from './OneRetry';
import {
  describeNetworkFailure,
  describeOpenAiFailure,
  hasAuthorizationErrorHeader,
  missingKeyError,
  OPENAI_ENDPOINT,
  openAiHeaders,
  readOpenAiOutputText
} from './OpenAiProtocol';

/**
 * Ranks one day in a single OpenAI Responses API call. Sent: the saved texts, the profile
 * and the titles of open items; never an image. Stands in for a model inside the OS.
 */
export class OpenAiNightRanker implements NightRanker {
  async rank(input: NightInput, apiKey: string): Promise<NightResult> {
    if (apiKey.trim().length === 0) {
      throw missingKeyError();
    }
    const body: string = buildNightBody(input);
    return withOneRetry<NightResult>(() => this.requestOnce(body, apiKey, input));
  }

  private async requestOnce(body: string, apiKey: string, input: NightInput): Promise<NightResult> {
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
    return readNightResult(readOpenAiOutputText(raw), input);
  }
}
