import { describe, expect, it } from '@ohos/hypium';
import { Suggestion } from '../../main/ets/model/Capture';
import { maskedKey, suggestionWhen } from '../../main/ets/components/DigestFormat';

function suggestion(start: string, end: string): Suggestion {
  return {
    kind: 'event',
    title: 'Concert',
    start: start,
    end: end,
    location: '',
    summary: '',
    actionable: true,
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
}
