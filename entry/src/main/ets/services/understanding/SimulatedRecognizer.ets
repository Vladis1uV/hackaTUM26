import { Recognizer } from '../../model/Recognizer';
import { DemoImage, findDemoImage, UNKNOWN_IMAGE_TEXT } from './DemoImageTexts';

/**
 * Stands in for text recognition on the emulator, which has none. Returns the known text of a
 * demo image; it does not open the image, and uses no network and no model.
 */
export class SimulatedRecognizer implements Recognizer {
  readonly simulated: boolean = true;

  async recognize(uri: string): Promise<string> {
    const known: DemoImage | undefined = findDemoImage(uri);
    return known === undefined ? UNKNOWN_IMAGE_TEXT : known.text;
  }
}
