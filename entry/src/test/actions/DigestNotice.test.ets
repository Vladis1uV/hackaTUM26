import { describe, expect, it } from '@ohos/hypium';
import {
  buildDigestNotice,
  DigestNotice,
  statusForPublishError
} from '../../main/ets/services/actions/DigestNotice';

function textFor(processed: number, understood: number, failed: number): string {
  const notice: DigestNotice | undefined = buildDigestNotice({
    processed: processed,
    understood: understood,
    failed: failed
  });
  return notice === undefined ? '' : notice.text;
}

export default function digestNoticeTest() {
  describe('buildDigestNotice', () => {
    it('gives no notice when nothing was processed', 0, () => {
      expect(buildDigestNotice({ processed: 0, understood: 0, failed: 0 })).assertUndefined();
    });

    it('gives no notice for a report that is not a real count', 0, () => {
      expect(buildDigestNotice({ processed: -2, understood: 0, failed: 0 })).assertUndefined();
      expect(buildDigestNotice({ processed: Number.NaN, understood: 1, failed: 0 })).assertUndefined();
      expect(buildDigestNotice({ processed: 0.4, understood: 0, failed: 0 })).assertUndefined();
    });

    it('carries a title', 0, () => {
      const notice: DigestNotice | undefined = buildDigestNotice({ processed: 1, understood: 1, failed: 0 });
      expect(notice !== undefined && notice.title === 'Your digest is ready').assertTrue();
    });

    it('says so when every item was understood', 0, () => {
      expect(textFor(3, 3, 0)).assertEqual('Looked at 3 saved items: all understood.');
    });

    it('uses the singular for one item', 0, () => {
      expect(textFor(1, 1, 0)).assertEqual('Looked at 1 saved item: all understood.');
    });

    it('gives both counts for a mixed run', 0, () => {
      expect(textFor(5, 3, 2)).assertEqual('Looked at 5 saved items: 3 understood, 2 not understood.');
    });

    it('says the items stay in the inbox when none was understood', 0, () => {
      expect(textFor(2, 0, 2))
        .assertEqual('Looked at 2 saved items: none understood. They stay in the inbox for the next run.');
    });

    it('never shows more understood or failed items than were processed', 0, () => {
      expect(textFor(2, 7, 0)).assertEqual('Looked at 2 saved items: all understood.');
      expect(textFor(4, 1, 9)).assertEqual('Looked at 4 saved items: 1 understood, 3 not understood.');
      expect(textFor(3, -1, 1))
        .assertEqual('Looked at 3 saved items: none understood. They stay in the inbox for the next run.');
    });
  });

  describe('statusForPublishError', () => {
    it('reads the two "notifications are off" codes as not allowed', 0, () => {
      expect(statusForPublishError(1600004)).assertEqual('notAllowed');
      expect(statusForPublishError(1600020)).assertEqual('notAllowed');
    });

    it('reads every other code as a failure', 0, () => {
      expect(statusForPublishError(1600001)).assertEqual('failed');
      expect(statusForPublishError(1600009)).assertEqual('failed');
      expect(statusForPublishError(0)).assertEqual('failed');
    });
  });
}
