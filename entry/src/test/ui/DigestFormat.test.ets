import { describe, expect, it } from '@ohos/hypium';
import { Suggestion } from '../../main/ets/model/Capture';
import { canAddToCalendar, maskedKey, suggestionWhen } from '../../main/ets/components/DigestFormat';

function suggestion(start: string, end: string, actionable: boolean = true): Suggestion {
  return {
    kind: 'event',
    title: 'Concert',
    start: start,
    end: end,
    location: '',
    summary: '',
    actionable: actionable,
    confidence: 'high'
  };
}

export default function digestFormatTest() {
  describe('suggestionWhen', () => {
    it('is empty when there is no date', 0, () => {
      expect(suggestionWhen(suggestion('', ''))).assertEqual('');
    });

    it('shows the start alone when the end is unknown', 0, () => {
      expect(suggestionWhen(suggestion('2026-12-12T20:00', ''))).assertEqual('2026-12-12 20:00');
    });

    it('shows start and end', 0, () => {
      expect(suggestionWhen(suggestion('2026-12-12T20:00', '2026-12-12T22:30')))
        .assertEqual('2026-12-12 20:00 – 2026-12-12 22:30');
    });
  });

  describe('maskedKey', () => {
    it('shows only the last four characters', 0, () => {
      expect(maskedKey('sk-ant-secret-abcd')).assertEqual('••••abcd');
    });

    it('hides a short key completely', 0, () => {
      expect(maskedKey('abcd')).assertEqual('••••');
      expect(maskedKey('')).assertEqual('••••');
    });
  });

  describe('canAddToCalendar', () => {
    it('offers an upcoming dated suggestion', 0, () => {
      expect(canAddToCalendar(suggestion('2026-12-12T20:00', ''))).assertTrue();
    });

    it('does not offer a suggestion without a date', 0, () => {
      expect(canAddToCalendar(suggestion('', ''))).assertFalse();
    });

    it('does not offer a suggestion the extractor marked not actionable', 0, () => {
      expect(canAddToCalendar(suggestion('2020-01-01T09:00', '', false))).assertFalse();
    });
  });
}
