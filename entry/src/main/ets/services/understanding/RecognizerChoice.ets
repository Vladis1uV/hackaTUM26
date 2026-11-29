import { Recognizer } from '../../model/Recognizer';
import { SimulatedRecognizer } from './SimulatedRecognizer';

/** The system capability of on-device text recognition (Core Vision Kit). */
export const OCR_CAPABILITY: string = 'SystemCapability.AI.OCR.TextRecognition';

/**
 * The real recognizer when the device has text recognition, otherwise the simulated one. The
 * real one is made by `makeReal`, so this choice has no Kit import and can be tested anywhere;
 * `chooseRecognizer()` in services/VisionKitRecognizer.ets supplies both arguments.
 */
export function pickRecognizer(canUse: (capability: string) => boolean, makeReal: () => Recognizer): Recognizer {
  return canUse(OCR_CAPABILITY) ? makeReal() : new SimulatedRecognizer();
}
