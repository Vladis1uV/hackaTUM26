import { describe, expect, it } from '@ohos/hypium';
import { cleanApiKey, maskedKey } from '../../main/ets/components/KeyFormat';

export default function keyFormatTest() {
  describe('maskedKey', () => {
    it('shows only the last four characters', 0, () => {
      expect(maskedKey('sk-proj-secret-abcd')).assertEqual('••••abcd');
    });

    it('hides a short key completely', 0, () => {
      expect(maskedKey('abcd')).assertEqual('••••');
      expect(maskedKey('')).assertEqual('••••');
    });
  });

  describe('cleanApiKey', () => {
    it('keeps a clean key as it is', 0, () => {
      expect(cleanApiKey('sk-proj-Ab_12-xY')).assertEqual('sk-proj-Ab_12-xY');
    });

    it('removes spaces, line breaks and invisible characters', 0, () => {
      expect(cleanApiKey(' sk-proj-Ab 12\nxY​ ')).assertEqual('sk-proj-Ab12xY');
    });

    it('refuses a key with a letter no key contains', 0, () => {
      expect(cleanApiKey('sk-proj-AbЗcd')).assertEqual('');
      expect(cleanApiKey('sk-proj-Abฟcd')).assertEqual('');
    });

    it('refuses an assignment pasted with the key', 0, () => {
      expect(cleanApiKey('OPENAI_API_KEY=sk-proj-Abcd')).assertEqual('');
    });

    it('refuses an empty input', 0, () => {
      expect(cleanApiKey('  \n ')).assertEqual('');
    });
  });
}
