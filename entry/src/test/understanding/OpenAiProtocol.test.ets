import { describe, expect, it } from '@ohos/hypium';
import { ExtractionError } from '../../main/ets/services/understanding/ExtractionError';
import {
  describeNetworkFailure,
  describeOpenAiFailure,
  HTTP_TIMEOUT_CODE,
  missingKeyError,
  OpenAiContent,
  openAiHeaders,
  OpenAiOutputItem,
  OpenAiResponse,
  readOpenAiOutputText
} from '../../main/ets/services/understanding/OpenAiProtocol';

const ANSWER: string = '{"text":"FRI 11 DEC 2026"}';

function responseWith(items: OpenAiOutputItem[], status: string): string {
  const response: OpenAiResponse = { status: status, output: items };
  return JSON.stringify(response);
}

function message(content: OpenAiContent[]): OpenAiOutputItem {
  const item: OpenAiOutputItem = { type: 'message', content: content };
  return item;
}

function outputText(text: string): OpenAiContent {
  const content: OpenAiContent = { type: 'output_text', text: text };
  return content;
}

function failureOf(raw: string): ExtractionError | undefined {
  try {
    readOpenAiOutputText(raw);
  } catch (e) {
    if (e instanceof ExtractionError) {
      return e;
    }
    throw e as Error;
  }
  return undefined;
}

export default function openAiProtocolTest() {
  describe('OpenAI request', () => {
    it('sends the key as a bearer token without surrounding spaces', 0, () => {
      expect(openAiHeaders('  sk-test  ')['authorization']).assertEqual('Bearer sk-test');
    });
  });

  describe('OpenAI answer', () => {
    it('reads the answer text after a reasoning item', 0, () => {
      const reasoning: OpenAiOutputItem = { type: 'reasoning' };
      expect(readOpenAiOutputText(responseWith([reasoning, message([outputText(ANSWER)])], 'completed')))
        .assertEqual(ANSWER);
    });

    it('treats a refusal as final', 0, () => {
      const refusal: OpenAiContent = { type: 'refusal', refusal: 'I cannot help with that.' };
      const error: ExtractionError | undefined = failureOf(responseWith([message([refusal])], 'completed'));
      expect(error !== undefined).assertTrue();
      expect((error as ExtractionError).retryable).assertFalse();
    });

    it('rejects an answer cut off by the token limit, as retryable', 0, () => {
      const response: OpenAiResponse = {
        status: 'incomplete',
        incomplete_details: { reason: 'max_output_tokens' },
        output: [message([outputText(ANSWER.substring(0, 8))])]
      };
      const error: ExtractionError | undefined = failureOf(JSON.stringify(response));
      expect(error !== undefined).assertTrue();
      expect((error as ExtractionError).retryable).assertTrue();
    });

    it('treats an answer stopped by the content filter as final', 0, () => {
      const response: OpenAiResponse = { status: 'incomplete', incomplete_details: { reason: 'content_filter' } };
      const error: ExtractionError | undefined = failureOf(JSON.stringify(response));
      expect(error !== undefined).assertTrue();
      expect((error as ExtractionError).retryable).assertFalse();
    });

    it('rejects a failed response, as retryable', 0, () => {
      const response: OpenAiResponse = { status: 'failed', error: { message: 'server_error' } };
      const error: ExtractionError | undefined = failureOf(JSON.stringify(response));
      expect(error !== undefined).assertTrue();
      expect((error as ExtractionError).retryable).assertTrue();
    });

    it('rejects valid-looking output on a response that is not completed', 0, () => {
      const statuses: string[] = ['cancelled', 'in_progress', 'queued', ''];
      for (let i = 0; i < statuses.length; i++) {
        const error: ExtractionError | undefined = failureOf(responseWith([message([outputText(ANSWER)])], statuses[i]));
        expect(statuses[i] + ':' + (error !== undefined)).assertEqual(statuses[i] + ':true');
      }
      const withoutStatus: OpenAiResponse = { output: [message([outputText(ANSWER)])] };
      expect(failureOf(JSON.stringify(withoutStatus)) !== undefined).assertTrue();
    });

    it('rejects a body that is not JSON and a response without a message', 0, () => {
      expect(failureOf('<html>Bad gateway</html>') !== undefined).assertTrue();
      expect(failureOf(responseWith([], 'completed')) !== undefined).assertTrue();
      expect(failureOf('{"status":"completed"}') !== undefined).assertTrue();
    });
  });

  describe('OpenAI failures', () => {
    it('sends a missing key to the Demo setup screen, without retry', 0, () => {
      const error: ExtractionError = missingKeyError();
      expect(error.message.includes('Demo setup')).assertTrue();
      expect(error.message.includes('Settings')).assertFalse();
      expect(error.retryable).assertFalse();
    });

    it('sends a rejected key to the Demo setup screen, without retry', 0, () => {
      const error: ExtractionError = describeOpenAiFailure(401, '{"error":{"message":"Incorrect API key"}}');
      expect(error.message.includes('Demo setup')).assertTrue();
      expect(error.message.includes('Settings')).assertFalse();
      expect(error.retryable).assertFalse();
    });

    it('does not retry a 429 caused by billing or quota', 0, () => {
      const bodies: string[] = [
        '{"error":{"type":"insufficient_quota","code":"credit_balance_exhausted","message":"x"}}',
        '{"error":{"code":"organization_spend_limit_exceeded"}}',
        '{"error":{"code":"project_spend_limit_exceeded"}}',
        '{"error":{"code":"organization_usage_limit_exceeded"}}',
        '{"error":{"type":"insufficient_quota"}}'
      ];
      for (let i = 0; i < bodies.length; i++) {
        const error: ExtractionError = describeOpenAiFailure(429, bodies[i]);
        expect(i + ':' + error.retryable).assertEqual(i + ':false');
        expect(error.message.includes('credit or quota')).assertTrue();
      }
    });

    it('retries a rate limit and a server error', 0, () => {
      expect(describeOpenAiFailure(429, '').retryable).assertTrue();
      expect(describeOpenAiFailure(429, '{"error":{"type":"rate_limit_error","code":"slow_down"}}').retryable)
        .assertTrue();
      expect(describeOpenAiFailure(500, '').retryable).assertTrue();
      expect(describeOpenAiFailure(503, 'not json').retryable).assertTrue();
    });

    it('shows the service detail of another failure, without retry', 0, () => {
      const error: ExtractionError = describeOpenAiFailure(400, '{"error":{"message":"Invalid schema"}}');
      expect(error.message.includes('Invalid schema')).assertTrue();
      expect(error.retryable).assertFalse();
    });

    it('retries a timeout and a network failure with a message fit to show', 0, () => {
      const timeout: ExtractionError = describeNetworkFailure(HTTP_TIMEOUT_CODE);
      expect(timeout.message.includes('in time')).assertTrue();
      expect(timeout.retryable).assertTrue();
      expect(describeNetworkFailure(2300007).retryable).assertTrue();
    });
  });
}
