import { describe, expect, it } from '@ohos/hypium';
import { Suggestion } from '../../main/ets/model/Capture';
import { ExtractionError } from '../../main/ets/services/understanding/ExtractionError';
import { withOneRetry } from '../../main/ets/services/understanding/OneRetry';

const RESULT: Suggestion = {
  kind: 'other',
  title: '',
  start: '',
  end: '',
  location: '',
  summary: '',
  actionable: false,
  confidence: 'low'
};

/** An attempt that fails with the given errors in turn, then succeeds, and counts its calls. */
class ScriptedAttempt {
  calls: number = 0;
  private readonly failures: Error[];

  constructor(failures: Error[]) {
    this.failures = failures;
  }

  async run(): Promise<Suggestion> {
    this.calls++;
    if (this.calls <= this.failures.length) {
      throw this.failures[this.calls - 1];
    }
    return RESULT;
  }
}

async function errorOf(attempt: ScriptedAttempt): Promise<Error | undefined> {
  try {
    await withOneRetry(() => attempt.run());
  } catch (e) {
    return e as Error;
  }
  return undefined;
}

export default function oneRetryTest() {
  describe('withOneRetry', () => {
    it('returns the first success without retrying', 0, async () => {
      const attempt: ScriptedAttempt = new ScriptedAttempt([]);
      expect(await withOneRetry(() => attempt.run())).assertEqual(RESULT);
      expect(attempt.calls).assertEqual(1);
    });

    it('retries a transient failure once', 0, async () => {
      const attempt: ScriptedAttempt = new ScriptedAttempt([new ExtractionError('busy', true)]);
      expect(await withOneRetry(() => attempt.run())).assertEqual(RESULT);
      expect(attempt.calls).assertEqual(2);
    });

    it('gives up after the second transient failure', 0, async () => {
      const attempt: ScriptedAttempt =
        new ScriptedAttempt([new ExtractionError('busy', true), new ExtractionError('still busy', true)]);
      const error: Error | undefined = await errorOf(attempt);
      expect(error !== undefined && error.message === 'still busy').assertTrue();
      expect(attempt.calls).assertEqual(2);
    });

    it('does not retry a final failure', 0, async () => {
      const attempt: ScriptedAttempt = new ScriptedAttempt([new ExtractionError('key rejected', false)]);
      const error: Error | undefined = await errorOf(attempt);
      expect(error !== undefined && error.message === 'key rejected').assertTrue();
      expect(attempt.calls).assertEqual(1);
    });

    it('does not retry an unexpected error', 0, async () => {
      const attempt: ScriptedAttempt = new ScriptedAttempt([new Error('bug')]);
      const error: Error | undefined = await errorOf(attempt);
      expect(error !== undefined && error.message === 'bug').assertTrue();
      expect(attempt.calls).assertEqual(1);
    });
  });
}
