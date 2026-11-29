import { Recognizer } from '../../model/Recognizer';
import { SimulatedRecognizer } from './SimulatedRecognizer';

/**
 * The OpenAI model when a key is saved; otherwise the offline simulation, so nothing is sent.
 * The app runs on the emulator only (CP-05), which has no on-device text recognition. The cloud
 * recognizer is made by the caller, so this choice has no Kit import and can be tested anywhere;
 * `chooseRecognizer()` in OpenAiVisionRecognizer.ets supplies it.
 */
export function pickRecognizer(hasKey: () => boolean, makeCloud: () => Recognizer): Recognizer {
  return hasKey() ? makeCloud() : new SimulatedRecognizer();
}
