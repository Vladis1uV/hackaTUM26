import { RecognitionSource, Recognizer } from '../../model/Recognizer';
import { DemoImage, demoImageFor, UNKNOWN_IMAGE_TEXT } from './DemoImageTexts';

/**
 * Stands in for text recognition on the emulator, which has none. It does not read the
 * image: a known demo image (by file name, see DemoImageTexts) gets its known text, and any
 * other image gets a short honest placeholder. No network, no model.
 */
export class SimulatedRecognizer implements Recognizer {
  readonly source: RecognitionSource = 'simulated';

  async recognize(uri: string): Promise<string> {
    const image: DemoImage | undefined = demoImageFor(uri);
    return image !== undefined ? image.text : UNKNOWN_IMAGE_TEXT;
  }
}
