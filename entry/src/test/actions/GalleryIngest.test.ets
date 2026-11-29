import { describe, expect, it } from '@ohos/hypium';
import { Capture } from '../../main/ets/model/Capture';
import { RecognitionSource, Recognizer } from '../../main/ets/model/Recognizer';
import { CaptureSink, GalleryIngest, IngestResult, sourceOfImage } from '../../main/ets/services/actions/GalleryIngest';
import { SimulatedRecognizer } from '../../main/ets/services/understanding/SimulatedRecognizer';
import { DEMO_IMAGES } from '../../main/ets/services/understanding/DemoImageTexts';
import { readCaptures } from '../../main/ets/data/CaptureValidation';

const POSTER: string = 'file://media/Photo/12/IMG_1732_011/poster-en-concert.jpg';
const SHOT: string = 'file://media/Photo/13/IMG_1732_012/Screenshot_20261129_101500.png';
const NOW: number = Date.UTC(2026, 10, 29, 9, 0);

/** An inbox in memory. */
class FakeSink implements CaptureSink {
  captures: Capture[] = [];
  refuse: boolean = false;

  hasImage(uri: string): boolean {
    return this.captures.some((c: Capture) => c.imageUri === uri);
  }

  add(capture: Capture): boolean {
    if (this.refuse) {
      return false;
    }
    this.captures.push(capture);
    return true;
  }
}

/** A real-looking recognizer with a fixed answer or error. */
class FakeRecognizer implements Recognizer {
  readonly source: RecognitionSource = 'device';
  calls: number = 0;
  private readonly text: string;
  private readonly error: string;

  constructor(text: string, error: string = '') {
    this.text = text;
    this.error = error;
  }

  async recognize(uri: string): Promise<string> {
    this.calls++;
    if (this.error.length > 0) {
      throw new Error(this.error);
    }
    return this.text;
  }
}

function ingestWith(recognizer: Recognizer, sink: FakeSink): GalleryIngest {
  let n: number = 0;
  return new GalleryIngest(() => recognizer, sink, () => `cap-${++n}`, () => NOW);
}

export default function galleryIngestTest() {
  describe('GalleryIngest', () => {
    it('turns a new image into a new capture with the simulated label', 0, async () => {
      const sink: FakeSink = new FakeSink();
      const result: IngestResult = await ingestWith(new SimulatedRecognizer(), sink).ingest([POSTER]);
      expect(result.added).assertEqual(1);
      const capture: Capture = sink.captures[0];
      expect(capture.id).assertEqual('cap-1');
      expect(capture.createdAt).assertEqual(NOW);
      expect(capture.source).assertEqual('photo');
      expect(capture.status).assertEqual('read');
      expect(capture.text).assertEqual(DEMO_IMAGES[0].text);
      expect(capture.imageUri).assertEqual(POSTER);
      expect(capture.recognitionSource).assertEqual('simulated');
    });

    it('leaves the label off for real recognition', 0, async () => {
      const sink: FakeSink = new FakeSink();
      await ingestWith(new FakeRecognizer('  text on the poster '), sink).ingest([POSTER]);
      expect(sink.captures[0].recognitionSource).assertEqual('device');
      expect(sink.captures[0].text).assertEqual('text on the poster');
    });

    it('ignores a uri already in the inbox, and a repeat in the same event', 0, async () => {
      const sink: FakeSink = new FakeSink();
      const recognizer: FakeRecognizer = new FakeRecognizer('text');
      const ingest: GalleryIngest = ingestWith(recognizer, sink);
      await ingest.ingest([POSTER]);
      const again: IngestResult = await ingest.ingest([POSTER, POSTER, SHOT, '']);
      expect(sink.captures.length).assertEqual(2);
      expect(again.added).assertEqual(1);
      expect(again.skipped).assertEqual(3);
      expect(recognizer.calls).assertEqual(2);
    });

    it('ignores a uri that two events deliver at the same time', 0, async () => {
      const sink: FakeSink = new FakeSink();
      const ingest: GalleryIngest = ingestWith(new FakeRecognizer('text'), sink);
      const both: IngestResult[] = await Promise.all([ingest.ingest([POSTER]), ingest.ingest([POSTER])]);
      expect(sink.captures.length).assertEqual(1);
      expect(both[0].added + both[1].added).assertEqual(1);
    });

    it('makes a failed capture with the message when recognition throws', 0, async () => {
      const sink: FakeSink = new FakeSink();
      const result: IngestResult =
        await ingestWith(new FakeRecognizer('', 'The image could not be decoded.'), sink).ingest([SHOT]);
      expect(result.added).assertEqual(1);
      expect(sink.captures[0].status).assertEqual('failed');
      expect(sink.captures[0].error).assertEqual('The image could not be decoded.');
      expect(sink.captures[0].source).assertEqual('screenshot');
    });

    it('makes no capture when a real recognizer finds no text', 0, async () => {
      const sink: FakeSink = new FakeSink();
      const result: IngestResult = await ingestWith(new FakeRecognizer('   '), sink).ingest([POSTER]);
      expect(result.empty).assertEqual(1);
      expect(sink.captures.length).assertEqual(0);
    });

    it('counts a capture the inbox could not save, and does not throw', 0, async () => {
      const sink: FakeSink = new FakeSink();
      sink.refuse = true;
      const result: IngestResult = await ingestWith(new FakeRecognizer('text'), sink).ingest([POSTER]);
      expect(result.unsaved).assertEqual(1);
    });

    it('keeps the uri and the source when the inbox is read back', 0, () => {
      const stored: string = `[{"id":"a","createdAt":1,"source":"photo","text":"t","status":"new","imageUri":"${POSTER}",` +
        '"recognitionSource":"cloud"},{"id":"b","createdAt":1,"source":"photo","text":"t","status":"new","imageUri":7,' +
        '"recognitionSource":"satellite"}]';
      const read: Capture[] = readCaptures(JSON.parse(stored) as Object).captures;
      expect(read[0].imageUri).assertEqual(POSTER);
      expect(read[0].recognitionSource).assertEqual('cloud');
      expect(read[1].imageUri).assertUndefined();
      expect(read[1].recognitionSource).assertUndefined();
    });

    it('reads an older capture with the simulated flag as simulated', 0, () => {
      const stored: string = '[{"id":"a","createdAt":1,"source":"screenshot","text":"t","status":"new",' +
        '"recognitionSimulated":true},{"id":"b","createdAt":1,"source":"photo","text":"t","status":"new",' +
        '"recognitionSimulated":"yes"}]';
      const read: Capture[] = readCaptures(JSON.parse(stored) as Object).captures;
      expect(read[0].recognitionSource).assertEqual('simulated');
      expect(read[0].recognitionSimulated).assertUndefined();
      expect(read[1].recognitionSource).assertUndefined();
    });

    it('takes a recognizer for every image, so a key saved later is used', 0, async () => {
      const sink: FakeSink = new FakeSink();
      let calls: number = 0;
      const ingest: GalleryIngest = new GalleryIngest(() => {
        calls++;
        return calls === 1 ? new SimulatedRecognizer() : new FakeRecognizer('read by the cloud');
      }, sink, () => `cap-${calls}`, () => NOW);
      await ingest.ingest([POSTER]);
      await ingest.ingest([SHOT]);
      expect(sink.captures[0].recognitionSource).assertEqual('simulated');
      expect(sink.captures[1].text).assertEqual('read by the cloud');
    });

    it('tells screenshots from photos by the file name', 0, () => {
      expect(sourceOfImage(SHOT)).assertEqual('screenshot');
      expect(sourceOfImage('file://media/Photo/1/x/social-post-recipe-reel.png')).assertEqual('screenshot');
      expect(sourceOfImage(POSTER)).assertEqual('photo');
      expect(sourceOfImage('file://media/Photo/1/x/IMG_20261129.jpg')).assertEqual('photo');
    });
  });
}
