import { describe, expect, it } from '@ohos/hypium';
import { Suggestion, SUGGESTION_KINDS } from '../../main/ets/model/Capture';
import { ExtractionError } from '../../main/ets/services/understanding/ExtractionError';
import { MAX_INPUT_CHARS, SYSTEM_PROMPT } from '../../main/ets/services/understanding/ExtractionPrompt';
import {
  buildOpenAiBody,
  describeNetworkFailure,
  describeOpenAiFailure,
  HTTP_TIMEOUT_CODE,
  missingKeyError,
  OPENAI_MODEL,
  OpenAiContent,
  openAiHeaders,
  OpenAiOutputItem,
  OpenAiResponse,
  parseOpenAiAnswer
} from '../../main/ets/services/understanding/OpenAiProtocol';
import { AnswerFields, answerFields, middayOf } from './ModelAnswer';

const NOW: Date = middayOf('2026-11-29');
const SAVED: Date = middayOf('2026-11-28');
const FUTURE: string = '2026-12-11T20:00';

interface InputMessage {
  role: string;
  content: string;
}

interface SchemaShape {
  type: string;
  required: string[];
  additionalProperties: boolean;
}

interface FormatShape {
  type: string;
  name: string;
  strict: boolean;
  schema: SchemaShape;
}

interface TextShape {
  format: FormatShape;
}

interface ReasoningShape {
  effort: string;
}

interface BodyShape {
  model: string;
  input: InputMessage[];
  text: TextShape;
  reasoning: ReasoningShape;
  max_output_tokens: number;
  store: boolean;
}

function body(text: string): BodyShape {
  return JSON.parse(buildOpenAiBody(text, SAVED, NOW)) as BodyShape;
}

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

function answerResponse(fields: AnswerFields): string {
  return responseWith([message([outputText(JSON.stringify(fields))])], 'completed');
}

function failureOf(raw: string): ExtractionError | undefined {
  try {
    parseOpenAiAnswer(raw, NOW);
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
    it('uses the model constant and a strict JSON schema', 0, () => {
      const sent: BodyShape = body('LIVE at the Old Tram Depot');
      expect(sent.model).assertEqual(OPENAI_MODEL);
      expect(sent.text.format.type).assertEqual('json_schema');
      expect(sent.text.format.strict).assertTrue();
      expect(sent.text.format.schema.additionalProperties).assertFalse();
      expect(sent.text.format.schema.required.length).assertEqual(8);
      expect(sent.store).assertFalse();
    });

    it('sends the shared prompt as the system message', 0, () => {
      const sent: BodyShape = body('x');
      expect(sent.input.length).assertEqual(2);
      expect(sent.input[0].role).assertEqual('system');
      expect(sent.input[0].content).assertEqual(SYSTEM_PROMPT);
      expect(sent.input[1].role).assertEqual('user');
    });

    it('sends only the saved text and the two dates', 0, () => {
      const user: string = body('dinner tomorrow 19:30').input[1].content;
      expect(user.includes('dinner tomorrow 19:30')).assertTrue();
      expect(user.includes('Text saved on: 2026-11-28 (Saturday)')).assertTrue();
      expect(user.includes('Current date: 2026-11-29 (Sunday)')).assertTrue();
      const keys: string[] = Object.keys(JSON.parse(buildOpenAiBody('x', SAVED, NOW)) as Record<string, Object>);
      expect(keys.join(',')).assertEqual('model,input,text,reasoning,max_output_tokens,store');
    });

    it('clips very long text', 0, () => {
      const long: string = 'a'.repeat(MAX_INPUT_CHARS + 500);
      const user: string = body(long).input[1].content;
      expect(user.includes('a'.repeat(MAX_INPUT_CHARS))).assertTrue();
      expect(user.includes('a'.repeat(MAX_INPUT_CHARS + 1))).assertFalse();
    });

    it('sends the key as a bearer token without surrounding spaces', 0, () => {
      expect(openAiHeaders('  sk-test  ')['authorization']).assertEqual('Bearer sk-test');
    });
  });

  describe('OpenAI answer', () => {
    it('reads a well-formed answer after a reasoning item', 0, () => {
      const reasoning: OpenAiOutputItem = { type: 'reasoning' };
      const raw: string = responseWith([reasoning, message([outputText(JSON.stringify(answerFields(FUTURE, true)))])],
        'completed');
      const result: Suggestion = parseOpenAiAnswer(raw, NOW);
      expect(result.start).assertEqual(FUTURE);
      expect(result.actionable).assertTrue();
    });

    it('treats a refusal as final', 0, () => {
      const refusal: OpenAiContent = { type: 'refusal', refusal: 'I cannot help with that.' };
      const error: ExtractionError | undefined = failureOf(responseWith([message([refusal])], 'completed'));
      expect(error !== undefined).assertTrue();
      expect((error as ExtractionError).retryable).assertFalse();
    });

    it('rejects an answer cut off by the token limit, as retryable', 0, () => {
      const cut: string = JSON.stringify(answerFields(FUTURE, true)).substring(0, 40);
      const response: OpenAiResponse = {
        status: 'incomplete',
        incomplete_details: { reason: 'max_output_tokens' },
        output: [message([outputText(cut)])]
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
      const text: string = JSON.stringify(answerFields(FUTURE, true));
      const statuses: string[] = ['cancelled', 'in_progress', 'queued', ''];
      for (let i = 0; i < statuses.length; i++) {
        const error: ExtractionError | undefined = failureOf(responseWith([message([outputText(text)])], statuses[i]));
        expect(statuses[i] + ':' + (error !== undefined)).assertEqual(statuses[i] + ':true');
      }
      const withoutStatus: OpenAiResponse = { output: [message([outputText(text)])] };
      expect(failureOf(JSON.stringify(withoutStatus)) !== undefined).assertTrue();
    });

    it('rejects a body that is not JSON and a response without a message', 0, () => {
      expect(failureOf('<html>Bad gateway</html>') !== undefined).assertTrue();
      expect(failureOf(responseWith([], 'completed')) !== undefined).assertTrue();
      expect(failureOf('{"status":"completed"}') !== undefined).assertTrue();
    });

    it('rejects answer text that does not follow the schema', 0, () => {
      expect(failureOf(responseWith([message([outputText('Sure! A concert on Friday.')])], 'completed')) !== undefined)
        .assertTrue();
      const fields: AnswerFields = answerFields(FUTURE, true);
      fields.kind = 'deadline';
      expect(failureOf(answerResponse(fields)) !== undefined).assertTrue();
    });

    it('never marks a past or impossible date actionable', 0, () => {
      expect(parseOpenAiAnswer(answerResponse(answerFields('2026-11-20T20:00', true)), NOW).actionable).assertFalse();
      expect(parseOpenAiAnswer(answerResponse(answerFields('2026-02-30T20:00', true)), NOW).actionable).assertFalse();
    });

    it('accepts every kind of the contract', 0, () => {
      for (let i = 0; i < SUGGESTION_KINDS.length; i++) {
        const fields: AnswerFields = answerFields(FUTURE, true);
        fields.kind = SUGGESTION_KINDS[i];
        expect(parseOpenAiAnswer(answerResponse(fields), NOW).kind).assertEqual(SUGGESTION_KINDS[i]);
      }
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
