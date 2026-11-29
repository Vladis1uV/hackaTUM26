import { describe, expect, it } from '@ohos/hypium';
import { RecognitionSource, Recognizer } from '../../main/ets/model/Recognizer';
import {
  DEMO_IMAGES, DemoImage, demoImageFor, fileNameOf, UNKNOWN_IMAGE_TEXT
} from '../../main/ets/services/understanding/DemoImageTexts';
import { OCR_CAPABILITY, pickRecognizer } from '../../main/ets/services/understanding/RecognizerChoice';
import { SimulatedRecognizer } from '../../main/ets/services/understanding/SimulatedRecognizer';
import poster from './fixtures/poster-en-concert.json';
import screenshot from './fixtures/social-post-event-screenshot.json';
import recipe from './fixtures/social-post-recipe-reel.json';
import hiking from './fixtures/social-post-hiking-route.json';

interface FixtureText {
  id: string;
  text: string;
}

/** Stands in for Core Vision Kit, which local tests cannot load. */
class FakeRealRecognizer implements Recognizer {
  readonly source: RecognitionSource;

  constructor(source: RecognitionSource = 'device') {
    this.source = source;
  }

  async recognize(uri: string): Promise<string> {
    return 'real text';
  }
}

export default function recognizerTest() {
  describe('Recognizer', () => {
    it('picks the real recognizer when the device can recognise text', 0, () => {
      let asked: string = '';
      const chosen: Recognizer = pickRecognizer((capability: string) => {
        asked = capability;
        return true;
      }, () => true, () => new FakeRealRecognizer(), () => new FakeRealRecognizer('cloud'));
      expect(asked).assertEqual(OCR_CAPABILITY);
      expect(chosen.source).assertEqual('device');
    });

    it('picks the cloud model without OCR when a key is saved', 0, () => {
      const chosen: Recognizer = pickRecognizer(() => false, () => true, () => new FakeRealRecognizer(),
        () => new FakeRealRecognizer('cloud'));
      expect(chosen.source).assertEqual('cloud');
    });

    it('picks the simulation without OCR and without a key, making neither real one', 0, () => {
      let made: boolean = false;
      const chosen: Recognizer = pickRecognizer(() => false, () => false, () => {
        made = true;
        return new FakeRealRecognizer();
      }, () => {
        made = true;
        return new FakeRealRecognizer('cloud');
      });
      expect(chosen.source).assertEqual('simulated');
      expect(made).assertFalse();
    });

    it('simulates the text of a known demo image by its file name', 0, async () => {
      const text: string =
        await new SimulatedRecognizer().recognize('file://media/Photo/12/IMG_1732_011/poster-en-concert.jpg');
      expect(text).assertEqual(DEMO_IMAGES[0].text);
    });

    it('gives an honest placeholder for an image it does not know', 0, async () => {
      expect(await new SimulatedRecognizer().recognize('file://media/Photo/3/IMG_1/Screenshot_20261129.png'))
        .assertEqual(UNKNOWN_IMAGE_TEXT);
      expect(await new SimulatedRecognizer().recognize('')).assertEqual(UNKNOWN_IMAGE_TEXT);
    });

    it('reads the file name from encoded and query uris', 0, () => {
      expect(fileNameOf('file://media/Photo/1/x/Poster%20EN-Concert%20(2).JPG')).assertEqual('poster en-concert (2).jpg');
      expect(fileNameOf('file://docs/a/b/social-post-recipe-reel.png?x=1')).assertEqual('social-post-recipe-reel.png');
      expect(fileNameOf('file://media/Photo/1/')).assertEqual('');
      const found: DemoImage | undefined = demoImageFor('file://a/MY-social-post-hiking-route-copy.jpeg');
      expect(found !== undefined && found.tag === 'social-post-hiking-route').assertTrue();
    });

    it('keeps every demo text equal to the fixture of the same id', 0, () => {
      const fixtures: FixtureText[] = [poster as FixtureText, screenshot as FixtureText, recipe as FixtureText,
        hiking as FixtureText];
      expect(DEMO_IMAGES.length).assertEqual(fixtures.length);
      for (const image of DEMO_IMAGES) {
        const fixture: FixtureText | undefined = fixtures.find((f: FixtureText) => f.id === image.tag);
        expect(fixture !== undefined).assertTrue();
        expect(image.text).assertEqual(fixture !== undefined ? fixture.text : '');
      }
    });
  });
}
