import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Suggestion } from '../../model/Capture';
import { Extractor } from '../../model/Extractor';
import { withOneRetry } from './OneRetry';
import {
  buildOpenAiBody,
  describeNetworkFailure,
  describeOpenAiFailure,
  hasAuthorizationErrorHeader,
  missingKeyError,
  OPENAI_ENDPOINT,
  openAiHeaders,
  parseOpenAiAnswer
} from './OpenAiProtocol';

/**
 * Cloud stand-in for the model that is meant to run inside the OS later, through the OpenAI
 * Responses API. Only the saved text and two dates leave the device, never a photo.
 */
export class OpenAiExtractor implements Extractor {
  async extract(text: string, apiKey: string, savedAt: Date, now: Date): Promise<Suggestion> {
    if (apiKey.trim().length === 0) {
      throw missingKeyError();
    }
    const body: string = buildOpenAiBody(text, savedAt, now);
    return withOneRetry(() => this.requestOnce(body, apiKey, now));
  }

  private async requestOnce(body: string, apiKey: string, now: Date): Promise<Suggestion> {
    const client: http.HttpRequest = http.createHttp();
    let response: http.HttpResponse;
    try {
      response = await client.request(OPENAI_ENDPOINT, {
        method: http.RequestMethod.POST,
        header: openAiHeaders(apiKey),
        extraData: body,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 60000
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
    return parseOpenAiAnswer(raw, now);
  }
}
