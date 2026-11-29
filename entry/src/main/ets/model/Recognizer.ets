/**
 * Turns an image into text on the device. Two implementations, chosen at runtime: the real
 * Core Vision Kit on the phone, and a simulation on the emulator, which has no text
 * recognition. The image never leaves the device in either case.
 */
export interface Recognizer {
  /**
   * True when the text does not come from reading the image: the screens label such a
   * capture "recognition simulated on the emulator".
   */
  readonly simulated: boolean;

  /**
   * The text in the image at `uri`, or '' when there is none. Throws an `Error` whose message
   * can be shown when the image cannot be read.
   */
  recognize(uri: string): Promise<string>;
}
