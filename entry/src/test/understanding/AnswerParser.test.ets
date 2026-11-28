import { describe, expect, it } from '@ohos/hypium';
import { Suggestion, SUGGESTION_KINDS } from '../../main/ets/model/Capture';
import { parseAnswer } from '../../main/ets/services/understanding/AnswerParser';
import { ExtractionError } from '../../main/ets/services/understanding/ExtractionError';
import { AnswerFields, answerFields, middayOf, responseWithAnswer, responseWithText } from './ModelAnswer';

const NOW: Date = middayOf('2026-11-29');
const FUTURE: string = '2026-12-11T20:00';

/** Returns the ExtractionError that parsing throws, or undefined when it returns a suggestion. */
function failureOf(raw: string): ExtractionError | undefined {
  try {
    parseAnswer(raw, NOW);
  } catch (e) {
    if (e instanceof ExtractionError) {
      return e;
    }
    throw e as Error;
  }
  return undefined;
}

/** The answer as JSON text with one field removed. */
function withoutField(field: string): string {
  const fields: Record<string, Object> =
    JSON.parse(JSON.stringify(answerFields(FUTURE, true))) as Record<string, Object>;
  const kept: Record<string, Object> = {};
  const keys: string[] = Object.keys(fields);
  for (let i = 0; i < keys.length; i++) {
    if (keys[i] !== field) {
      kept[keys[i]] = fields[keys[i]];
    }
  }
  return JSON.stringify(kept);
}

export default function answerParserTest() {
  describe('parseAnswer', () => {
    it('reads a well-formed answer', 0, () => {
      const result: Suggestion = parseAnswer(responseWithAnswer(answerFields(FUTURE, true)), NOW);
      expect(result.kind).assertEqual('event');
      expect(result.title).assertEqual('Concert');
      expect(result.start).assertEqual(FUTURE);
      expect(result.actionable).assertTrue();
    });

    it('rejects a response body that is not JSON', 0, () => {
      const error: ExtractionError | undefined = failureOf('<html>Bad gateway</html>');
      expect(error !== undefined).assertTrue();
      expect((error as ExtractionError).retryable).assertTrue();
    });

    it('rejects answer text that is not JSON', 0, () => {
      expect(failureOf(responseWithText('Sure! Here is the event: concert on Friday.', 'end_turn')) !== undefined)
        .assertTrue();
    });

    it('rejects answer JSON that is not an object', 0, () => {
      expect(failureOf(responseWithText('[]', 'end_turn')) !== undefined).assertTrue();
      expect(failureOf(responseWithText('null', 'end_turn')) !== undefined).assertTrue();
      expect(failureOf(responseWithText('"event"', 'end_turn')) !== undefined).assertTrue();
    });

    it('rejects an answer with any field missing', 0, () => {
      const fields: string[] = ['kind', 'title', 'start', 'end', 'location', 'summary', 'actionable', 'confidence'];
      for (let i = 0; i < fields.length; i++) {
        expect(failureOf(responseWithText(withoutField(fields[i]), 'end_turn')) !== undefined).assertTrue();
      }
    });

    it('rejects an answer with a field of the wrong type', 0, () => {
      const text: string = JSON.stringify(answerFields(FUTURE, true)).replace('"actionable":true', '"actionable":"yes"');
      expect(failureOf(responseWithText(text, 'end_turn')) !== undefined).assertTrue();
    });

    it('rejects a confidence outside the schema', 0, () => {
      const fields: AnswerFields = answerFields(FUTURE, true);
      fields.confidence = 'certain';
      expect(failureOf(responseWithAnswer(fields)) !== undefined).assertTrue();
    });

    it('rejects a kind outside the contract, including the old ones', 0, () => {
      const kinds: string[] = ['deadline', 'place', 'idea', 'poster', 'Event', ''];
      for (let i = 0; i < kinds.length; i++) {
        const fields: AnswerFields = answerFields(FUTURE, true);
        fields.kind = kinds[i];
        expect(kinds[i] + ':' + (failureOf(responseWithAnswer(fields)) !== undefined)).assertEqual(kinds[i] + ':true');
      }
    });

    it('accepts every kind of the contract', 0, () => {
      for (let i = 0; i < SUGGESTION_KINDS.length; i++) {
        const fields: AnswerFields = answerFields(FUTURE, true);
        fields.kind = SUGGESTION_KINDS[i];
        expect(parseAnswer(responseWithAnswer(fields), NOW).kind).assertEqual(SUGGESTION_KINDS[i]);
      }
    });

    it('never marks other actionable, even with a future date', 0, () => {
      const fields: AnswerFields = answerFields(FUTURE, true);
      fields.kind = 'other';
      expect(parseAnswer(responseWithAnswer(fields), NOW).actionable).assertFalse();
    });

    it('drops an impossible date and never marks it actionable', 0, () => {
      const result: Suggestion = parseAnswer(responseWithAnswer(answerFields('2026-02-30T20:00', true)), NOW);
      expect(result.start).assertEqual('');
      expect(result.actionable).assertFalse();
    });

    it('drops a date in the wrong format and never marks it actionable', 0, () => {
      const result: Suggestion = parseAnswer(responseWithAnswer(answerFields('11 Dec 2026, 20:00', true)), NOW);
      expect(result.start).assertEqual('');
      expect(result.actionable).assertFalse();
    });

    it('never marks a past date actionable', 0, () => {
      const result: Suggestion = parseAnswer(responseWithAnswer(answerFields('2026-11-20T20:00', true)), NOW);
      expect(result.start).assertEqual('2026-11-20T20:00');
      expect(result.actionable).assertFalse();
    });

    it('drops an end that is not after the start', 0, () => {
      const fields: AnswerFields = answerFields(FUTURE, true);
      fields.end = '2026-12-11T19:00';
      expect(parseAnswer(responseWithAnswer(fields), NOW).end).assertEqual('');
    });

    it('treats a refusal as final', 0, () => {
      const error: ExtractionError | undefined = failureOf(responseWithText('', 'refusal'));
      expect(error !== undefined).assertTrue();
      expect((error as ExtractionError).retryable).assertFalse();
    });

    it('rejects an answer cut off by the token limit', 0, () => {
      const cut: string = JSON.stringify(answerFields(FUTURE, true)).substring(0, 40);
      const error: ExtractionError | undefined = failureOf(responseWithText(cut, 'max_tokens'));
      expect(error !== undefined).assertTrue();
      expect((error as ExtractionError).retryable).assertTrue();
    });

    it('rejects truncated answer text even without a stop reason', 0, () => {
      const cut: string = JSON.stringify(answerFields(FUTURE, true)).substring(0, 40);
      expect(failureOf(responseWithText(cut, 'end_turn')) !== undefined).assertTrue();
    });

    it('rejects a response with no text block', 0, () => {
      expect(failureOf('{"type":"message","stop_reason":"end_turn","content":[]}') !== undefined).assertTrue();
      expect(failureOf('{"type":"message","stop_reason":"end_turn"}') !== undefined).assertTrue();
    });
  });
}
