import { describe, expect, it } from '@ohos/hypium';
import {
  buildDigestNotice,
  DigestNotice,
  DigestNotifyResult,
  resultForPublishError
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

  describe('resultForPublishError', () => {
    it('reads the two "notifications are off" codes as not allowed', 0, () => {
      expect(resultForPublishError(1600004, undefined).status).assertEqual('notAllowed');
      expect(resultForPublishError(1600020, undefined).status).assertEqual('notAllowed');
    });

    it('reads a category the user switched off as not allowed, and says which kind', 0, () => {
      const result: DigestNotifyResult = resultForPublishError(1600005, false);
      expect(result.status).assertEqual('notAllowed');
      expect(result.message)
        .assertEqual('Service notifications are switched off for this app, so the digest was not announced.');
    });

    it('does not blame the user when the category is missing or could not be read', 0, () => {
      const result: DigestNotifyResult = resultForPublishError(1600005, undefined);
      expect(result.status).assertEqual('failed');
      expect(result.message).assertEqual('The digest notification could not be sent (error 1600005).');
    });

    it('reads a slot error for a category that is switched on as a failure', 0, () => {
      expect(resultForPublishError(1600005, true).status).assertEqual('failed');
    });

    it('ignores the category state for every other code', 0, () => {
      expect(resultForPublishError(1600001, false).status).assertEqual('failed');
      expect(resultForPublishError(1600004, true).status).assertEqual('notAllowed');
    });

    it('reads every other code as a failure that names the code', 0, () => {
      expect(resultForPublishError(1600001, undefined).status).assertEqual('failed');
      expect(resultForPublishError(1600009, undefined).message)
        .assertEqual('The digest notification could not be sent (error 1600009).');
      expect(resultForPublishError(0, undefined).status).assertEqual('failed');
    });

    it('reads an error without a code as a failure without inventing one', 0, () => {
      const result: DigestNotifyResult = resultForPublishError(undefined, undefined);
      expect(result.status).assertEqual('failed');
      expect(result.message).assertEqual('The digest notification could not be sent.');
    });
  });
}
