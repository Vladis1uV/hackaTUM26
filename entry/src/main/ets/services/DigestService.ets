import { Capture } from '../model/Capture';
import { ClaudeExtractor } from './ClaudeExtractor';

/** Outcome of one digest run, for the morning summary. */
export interface DigestReport {
  processed: number;
  understood: number;
  failed: number;
}

/**
 * The "night" step: goes through everything saved since the last run and asks the
 * model what each item was. Items are handled one by one so a single failure does
 * not lose the rest, and failed items stay in the inbox for the next run.
 */
export class DigestService {
  private readonly extractor: ClaudeExtractor;

  constructor(extractor: ClaudeExtractor) {
    this.extractor = extractor;
  }

  /** Captures still waiting for a digest run. */
  pending(captures: Capture[]): Capture[] {
    return captures.filter((capture: Capture) => capture.status === 'new' || capture.status === 'failed');
  }

  /**
   * Updates the given captures in place and reports progress after each item,
   * so the caller can persist and redraw between items.
   */
  async run(captures: Capture[], apiKey: string, now: Date,
    onItemDone: (capture: Capture) => void): Promise<DigestReport> {
    const report: DigestReport = { processed: 0, understood: 0, failed: 0 };
    const queue: Capture[] = this.pending(captures);
    for (let i = 0; i < queue.length; i++) {
      const capture: Capture = queue[i];
      try {
        // Relative dates in a capture are read from the day it was saved, not from tonight.
        capture.suggestion = await this.extractor.extract(capture.text, apiKey, new Date(capture.createdAt), now);
        capture.status = 'digested';
        capture.error = undefined;
        report.understood++;
      } catch (e) {
        capture.status = 'failed';
        capture.error = (e as Error).message;
        report.failed++;
      }
      report.processed++;
      onItemDone(capture);
    }
    return report;
  }
}
