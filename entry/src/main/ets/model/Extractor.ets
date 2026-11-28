import { Suggestion } from './Capture';

/**
 * Turns one saved text into a suggestion. Implementations name the provider; the digest
 * depends only on this interface.
 */
export interface Extractor {
  /**
   * Returns a validated suggestion, or throws an Error whose message can be shown as it is.
   *
   * @param text the recognised or typed text; the only content sent to the model.
   * @param apiKey the provider key from Settings.
   * @param savedAt when the user saved the text; the reference for relative dates.
   * @param now the current time; decides whether the result is still actionable.
   */
  extract(text: string, apiKey: string, savedAt: Date, now: Date): Promise<Suggestion>;
}
