import { describe, expect, it } from '@ohos/hypium';
import { Recognizer } from '../../main/ets/model/Recognizer';
import { OPENAI_MODEL } from '../../main/ets/services/understanding/OpenAiProtocol';
import {
  buildVisionBody, NO_TEXT_MARK, readVisionText, VISION_MAX_SIDE, VISION_PROMPT, visionSize
} from '../../main/ets/services/understanding/OpenAiVisionProtocol';
import { pickRecognizer } from '../../main/ets/services/understanding/RecognizerChoice';

interface ContentPart {
  type: string;
  text?: string;
  image_url?: string;
  detail?: string;
}

interface Message {
  role: string;
  content: ContentPart[];
}

interface VisionBody {
  model: string;
  input: Message[];
  store: boolean;
}

/** A Responses API answer whose output text is `text`. */
function completed(text: string): string {
  return '{"status":"completed","output":[{"type":"message","content":[{"type":"output_text","text":' +
    JSON.stringify(text) + '}]}]}';
}

class NamedRecognizer implements Recognizer {
  readonly simulated: boolean;
  readonly name: string;

  constructor(name: string, simulated: boolean) {
    this.name = name;
    this.simulated = simulated;
  }

  async recognize(uri: string): Promise<string> {
    return this.name;
  }
}

export default function openAiVisionTest() {
  describe('OpenAiVisionProtocol', () => {
    it('sends the prompt and the image as a JPEG data url, and stores nothing', 0, () => {
      const body: VisionBody = JSON.parse(buildVisionBody('QUJD')) as VisionBody;
      expect(body.model).assertEqual(OPENAI_MODEL);
      expect(body.store).assertFalse();
      expect(body.input.length).assertEqual(1);
      const parts: ContentPart[] = body.input[0].content;
      expect(parts[0].type).assertEqual('input_text');
      expect(parts[0].text).assertEqual(VISION_PROMPT);
      expect(parts[1].type).assertEqual('input_image');
      expect(parts[1].image_url).assertEqual('data:image/jpeg;base64,QUJD');
    });

    it('reads the transcribed text, and the no-text mark as empty', 0, () => {
      expect(readVisionText(completed('  TIFFANY DAYS\nlive tomorrow 20:00 \n'))).assertEqual('TIFFANY DAYS\nlive tomorrow 20:00');
      expect(readVisionText(completed(NO_TEXT_MARK))).assertEqual('');
    });

    it('throws a showable error for an unusable answer', 0, () => {
      let message: string = '';
      try {
        readVisionText('{"status":"incomplete","output":[]}');
      } catch (e) {
        message = (e as Error).message;
      }
      expect(message.length > 0).assertTrue();
    });

    it('scales the longer side down to the limit and never up', 0, () => {
      expect(visionSize(1320, 2856).join()).assertEqual(`${Math.round(1320 * VISION_MAX_SIDE / 2856)},${VISION_MAX_SIDE}`);
      expect(visionSize(3000, 1000).join()).assertEqual(`${VISION_MAX_SIDE},427`);
      expect(visionSize(800, 600).join()).assertEqual('800,600');
    });
  });

  describe('pickRecognizer with a stand-in', () => {
    it('takes the real recognizer when there is OCR, the stand-in when there is not', 0, () => {
      const real = (): Recognizer => new NamedRecognizer('real', false);
      const standIn = (): Recognizer => new NamedRecognizer('cloud', true);
      expect((pickRecognizer(() => true, real, standIn) as NamedRecognizer).name).assertEqual('real');
      expect((pickRecognizer(() => false, real, standIn) as NamedRecognizer).name).assertEqual('cloud');
      expect(pickRecognizer(() => false, real).simulated).assertTrue();
    });
  });
}
