import { Recognizer } from '../model/Recognizer';
import { OcrService } from './OcrService';
import { pickRecognizer } from './understanding/RecognizerChoice';

/** Real text recognition on the device, through Core Vision Kit (`OcrService`). */
export class VisionKitRecognizer implements Recognizer {
  readonly simulated: boolean = false;
  private readonly ocr: OcrService = new OcrService();

  recognize(uri: string): Promise<string> {
    return this.ocr.recognizeFromUri(uri);
  }
}

/**
 * The recognizer for this device: Core Vision Kit where it exists (the phone), the simulation
 * where it does not (the emulator).
 */
export function chooseRecognizer(): Recognizer {
  return pickRecognizer((capability: string) => canIUse(capability), () => new VisionKitRecognizer());
}
