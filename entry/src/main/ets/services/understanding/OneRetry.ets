import { ExtractionError } from './ExtractionError';

/**
 * Runs `attempt` and, when it fails with a retryable ExtractionError, runs it once more.
 * Anything that is not an ExtractionError is passed on unchanged.
 */
export async function withOneRetry<T>(attempt: () => Promise<T>): Promise<T> {
  try {
    return await attempt();
  } catch (e) {
    if (e instanceof ExtractionError && e.retryable) {
      return await attempt();
    }
    throw e as Error;
  }
}
