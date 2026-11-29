import { describe, expect, it } from '@ohos/hypium';
import { Recognizer } from '../../main/ets/model/Recognizer';
import {
  DEMO_IMAGES, DemoImage, findDemoImage, UNKNOWN_IMAGE_TEXT
} from '../../main/ets/services/understanding/DemoImageTexts';
import { pickRecognizer } from '../../main/ets/services/understanding/PickRecognizer';
import { SimulatedRecognizer } from '../../main/ets/services/understanding/SimulatedRecognizer';
import posterFixture from './fixtures/poster-en-concert.json';
import screenshotFixture from './fixtures/social-post-event-screenshot.json';

interface FixtureText {
  id: string;
  text: string;
}

class StubRecognizer implements Recognizer {
  readonly simulated: boolean;

  constructor(simulated: boolean) {
    this.simulated = simulated;
  }

  async recognize(uri: string): Promise<string> {
    return uri;
  }
}

function demoText(fixtureId: string): string {
  const image: DemoImage | undefined = DEMO_IMAGES.find((d: DemoImage) => d.fixtureId === fixtureId);
  return image === undefined ? '' : image.text;
}

export default function recognizerTest() {
  describe('recognizer', () => {
    it('the demo poster and screenshot have the texts of their fixtures', 0, () => {
      const fixtures: FixtureText[] = [posterFixture as FixtureText, screenshotFixture as FixtureText];
      for (let i = 0; i < fixtures.length; i++) {
        expect(demoText(fixtures[i].id)).assertEqual(fixtures[i].text);
      }
      expect(DEMO_IMAGES.length).assertEqual(2);
    });

    it('a demo image is found by the fixture id in its file name, in any case', 0, () => {
      const poster: DemoImage | undefined =
        findDemoImage('file://media/Photo/12/IMG_1/Poster-EN-Concert.jpg');
      expect(poster !== undefined && poster.fixtureId === 'poster-en-concert').assertTrue();
      const shot: DemoImage | undefined =
        findDemoImage('/data/storage/el2/base/social-post-event-screenshot_2.png?width=100');
      expect(shot !== undefined && shot.fixtureId === 'social-post-event-screenshot').assertTrue();
    });

    it('only the file name is matched, not the folders or the query', 0, () => {
      expect(findDemoImage('file://media/poster-en-concert/IMG_20261129.jpg')).assertUndefined();
      expect(findDemoImage('file://media/Photo/1/IMG_1.jpg?name=poster-en-concert')).assertUndefined();
      expect(findDemoImage('')).assertUndefined();
    });

    it('the simulated recognizer returns the demo text and says it is simulated', 0, async () => {
      const recognizer: SimulatedRecognizer = new SimulatedRecognizer();
      expect(recognizer.simulated).assertTrue();
      const text: string = await recognizer.recognize('file://media/Photo/3/poster-en-concert.jpg');
      expect(text).assertEqual(demoText('poster-en-concert'));
    });

    it('an unknown image gives the honest placeholder instead of an error', 0, async () => {
      const text: string = await new SimulatedRecognizer().recognize('file://media/Photo/9/IMG_20261129_101500.jpg');
      expect(text).assertEqual(UNKNOWN_IMAGE_TEXT);
    });

    it('with text recognition, the real recognizer is picked', 0, () => {
      const picked: Recognizer = pickRecognizer(true, () => new StubRecognizer(false), () => new StubRecognizer(true));
      expect(picked.simulated).assertFalse();
    });

    it('without text recognition, the simulated recognizer is picked', 0, () => {
      let realMade: boolean = false;
      const picked: Recognizer = pickRecognizer(false, () => {
        realMade = true;
        return new StubRecognizer(false);
      }, () => new StubRecognizer(true));
      expect(picked.simulated).assertTrue();
      expect(realMade).assertFalse();
    });
  });
}
