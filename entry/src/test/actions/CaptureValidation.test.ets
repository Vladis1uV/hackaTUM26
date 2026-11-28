import { describe, expect, it } from '@ohos/hypium';
import { Capture, Suggestion } from '../../main/ets/model/Capture';
import { CaptureReadResult, readCaptures } from '../../main/ets/data/CaptureValidation';

function read(json: string): CaptureReadResult {
  return readCaptures(JSON.parse(json) as Object | null);
}

const SUGGESTION: string = '"title":"t","start":"","end":"","location":"","summary":"s","actionable":true,' +
  '"confidence":"high"';

function entry(extra: string): string {
  return `{"id":"a","createdAt":1,"source":"photo","text":"x","status":"digested"${extra}}`;
}

export default function captureValidationTest() {
  describe('readCaptures', () => {
    it('reports a file that does not hold a list', 0, () => {
      expect(read('null').isList).assertFalse();
      expect(read('{"id":"a"}').isList).assertFalse();
      expect(read('"text"').captures.length).assertEqual(0);
    });

    it('reads an empty list', 0, () => {
      const result: CaptureReadResult = read('[]');
      expect(result.isList).assertTrue();
      expect(result.captures.length).assertEqual(0);
      expect(result.dropped).assertEqual(0);
    });

    it('accepts every source of the contract', 0, () => {
      const result: CaptureReadResult = read('[' +
        '{"id":"1","createdAt":1,"source":"photo","text":"","status":"new"},' +
        '{"id":"2","createdAt":2,"source":"screenshot","text":"","status":"new"},' +
        '{"id":"3","createdAt":3,"source":"note","text":"","status":"new"},' +
        '{"id":"4","createdAt":4,"source":"call","text":"","status":"new"},' +
        '{"id":"5","createdAt":5,"source":"message","text":"","status":"new"}]');
      expect(result.captures.length).assertEqual(5);
      expect(result.dropped).assertEqual(0);
    });

    it('drops broken entries and keeps the rest', 0, () => {
      const result: CaptureReadResult = read('[null, 7, "x", [], {},' +
        '{"id":"","createdAt":1,"source":"note","text":"","status":"new"},' +
        '{"id":"b","createdAt":"1","source":"note","text":"","status":"new"},' +
        '{"id":"c","createdAt":1,"source":"fax","text":"","status":"new"},' +
        '{"id":"d","createdAt":1,"source":"note","text":"","status":"lost"},' +
        '{"id":"e","createdAt":1,"source":"note","status":"new"},' +
        '{"id":"ok","createdAt":1,"source":"note","text":"","status":"new"}]');
      expect(result.captures.length).assertEqual(1);
      expect(result.captures[0].id).assertEqual('ok');
      expect(result.dropped).assertEqual(10);
    });

    it('keeps the demo flag only when it is the boolean true', 0, () => {
      const result: CaptureReadResult = read('[' +
        '{"id":"1","createdAt":1,"source":"note","text":"","status":"new","demo":true},' +
        '{"id":"2","createdAt":1,"source":"note","text":"","status":"new","demo":false},' +
        '{"id":"3","createdAt":1,"source":"note","text":"","status":"new","demo":"true"},' +
        '{"id":"4","createdAt":1,"source":"note","text":"","status":"new","demo":1},' +
        '{"id":"5","createdAt":1,"source":"note","text":"","status":"new"}]');
      expect(result.captures.length).assertEqual(5);
      expect(result.captures[0].demo).assertEqual(true);
      for (let i = 1; i < 5; i++) {
        expect(result.captures[i].demo).assertUndefined();
      }
    });

    it('sends a capture with an unreadable suggestion back to the queue', 0, () => {
      const capture: Capture = read(`[${entry(',"suggestion":{"kind":"event","title":7}')}]`).captures[0];
      expect(capture.suggestion).assertUndefined();
      expect(capture.status).assertEqual('new');
      const withNull: Capture = read(`[${entry(',"suggestion":null')}]`).captures[0];
      expect(withNull.suggestion).assertUndefined();
      expect(withNull.status).assertEqual('new');
    });

    it('keeps a kind of the contract and reads a legacy kind as other', 0, () => {
      const kept: Capture = read(`[${entry(`,"suggestion":{"kind":"social_post",${SUGGESTION}}`)}]`).captures[0];
      expect((kept.suggestion as Suggestion).kind).assertEqual('social_post');
      expect(kept.status).assertEqual('digested');
      const legacy: Capture = read(`[${entry(`,"suggestion":{"kind":"deadline",${SUGGESTION}}`)}]`).captures[0];
      expect((legacy.suggestion as Suggestion).kind).assertEqual('other');
      expect((legacy.suggestion as Suggestion).title).assertEqual('t');
      expect(legacy.status).assertEqual('digested');
    });

    it('keeps a valid rarity with its reason', 0, () => {
      const capture: Capture =
        read(`[${entry(`,"suggestion":{"kind":"event",${SUGGESTION},"rarity":0.75,"rarityReason":"r"}`)}]`).captures[0];
      expect((capture.suggestion as Suggestion).rarity).assertEqual(0.75);
      expect((capture.suggestion as Suggestion).rarityReason).assertEqual('r');
    });

    it('reads a rarity outside 0 to 1, or without a reason, as not scored', 0, () => {
      const cases: string[] = ['"rarity":1.5,"rarityReason":"r"', '"rarity":-0.1,"rarityReason":"r"',
        '"rarity":"0.5","rarityReason":"r"', '"rarity":0.5', '"rarityReason":"r"', '"rarity":0.5,"rarityReason":7'];
      for (let i = 0; i < cases.length; i++) {
        const capture: Capture =
          read(`[${entry(`,"suggestion":{"kind":"event",${SUGGESTION},${cases[i]}}`)}]`).captures[0];
        expect((capture.suggestion as Suggestion).rarity).assertUndefined();
        expect((capture.suggestion as Suggestion).rarityReason).assertUndefined();
        expect((capture.suggestion as Suggestion).kind).assertEqual('event');
      }
    });
  });
}
