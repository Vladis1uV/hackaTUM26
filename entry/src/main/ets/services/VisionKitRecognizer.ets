import { Recognizer } from '../model/Recognizer';
import { OcrService } from './OcrService';
import { pickRecognizer } from './understanding/RecognizerChoice';
import { SimulatedRecognizer } from './understanding/SimulatedRecognizer';
import { OpenAiVisionRecognizer } from './OpenAiVisionRecognizer';

/** Real text recognition on the device, through Core Vision Kit (`OcrService`). */
export class VisionKitRecognizer implements Recognizer {
  readonly simulated: boolean = false;
  private readonly ocr: OcrService = new OcrService();

  recognize(uri: string): Promise<string> {
    return this.ocr.recognizeFromUri(uri);
  }
}

/**
 * The recognizer for this device: Core Vision Kit where it exists (the phone). Where it does
 * not (the emulator), the OpenAI model reads the image when `apiKey` gives a key, and the
 * offline simulation is used without one.
 */
export function chooseRecognizer(apiKey?: () => string): Recognizer {
  const key: () => string = apiKey !== undefined ? apiKey : () => '';
  return pickRecognizer((capability: string) => canIUse(capability), () => new VisionKitRecognizer(),
    () => new OpenAiVisionRecognizer(key, new SimulatedRecognizer()));
}
