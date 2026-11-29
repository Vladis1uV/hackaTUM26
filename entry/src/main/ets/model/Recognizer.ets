/**
 * Where the text of an image came from:
 * - `device`: read on the phone by Core Vision Kit; the image never left it;
 * - `cloud`: read by the OpenAI model on the emulator, which has no on-device recognition;
 *   the image was sent to OpenAI;
 * - `simulated`: not read at all; the offline stub over known demo images.
 */
export type RecognitionSource = 'device' | 'cloud' | 'simulated';

export const RECOGNITION_SOURCES: RecognitionSource[] = ['device', 'cloud', 'simulated'];

/** Turns an image into text. Chosen at runtime by `chooseRecognizer`. */
export interface Recognizer {
  /** Where its text comes from; the screens label `cloud` and `simulated` captures. */
  readonly source: RecognitionSource;

  /**
   * The text in the image at `uri`, or '' when there is none. Throws an `Error` whose message
   * can be shown when the image cannot be read.
   */
  recognize(uri: string): Promise<string>;
}
