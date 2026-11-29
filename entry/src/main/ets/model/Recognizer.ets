/**
 * Turns an image on the device into text. The image never leaves the device.
 *
 * `simulated` is true when the text does not come from reading the image (the emulator has no
 * text recognition), so the screens can label it.
 */
export interface Recognizer {
  readonly simulated: boolean;

  /** The recognised text, possibly empty. Throws an Error whose message can be shown. */
  recognize(uri: string): Promise<string>;
}
