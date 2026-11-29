import { describe, expect, it } from '@ohos/hypium';
import { Capture } from '../../main/ets/model/Capture';
import { CaptureReadResult, readCaptures } from '../../main/ets/data/CaptureValidation';

function read(text: string): CaptureReadResult {
  return readCaptures(JSON.parse(text) as Object | null);
}

function one(extra: string): string {
  return `{"id":"a","createdAt":1,"source":"photo","text":"x","status":"read"${extra}}`;
}

export default function captureValidationTest() {
  describe('readCaptures', () => {
    it('reports a file that does not hold a list', 0, () => {
      expect(read('{"captures":[]}').isList).assertFalse();
      expect(read('null').isList).assertFalse();
    });

    it('reads an empty list', 0, () => {
      const result: CaptureReadResult = read('[]');
      expect(result.isList).assertTrue();
      expect(result.captures.length).assertEqual(0);
      expect(result.dropped).assertEqual(0);
    });

    it('accepts both sources and every status of the contract', 0, () => {
      const result: CaptureReadResult = read(
        '[{"id":"1","createdAt":1,"source":"photo","text":"","status":"new"},' +
        '{"id":"2","createdAt":1,"source":"screenshot","text":"t","status":"read"},' +
        '{"id":"3","createdAt":1,"source":"photo","text":"","status":"failed","error":"e"}]');
      expect(result.captures.length).assertEqual(3);
      expect(result.captures[2].error).assertEqual('e');
    });

    it('drops captures of older builds whose source or status no longer exists, and counts them', 0, () => {
      const result: CaptureReadResult = read(
        '[{"id":"n","createdAt":1,"source":"note","text":"t","status":"new"},' +
        '{"id":"c","createdAt":1,"source":"call","text":"t","status":"digested","demo":true},' +
        '{"id":"d","createdAt":1,"source":"photo","text":"t","status":"digested"},' +
        '{"id":"k","createdAt":1,"source":"photo","text":"t","status":"read"}]');
      expect(result.captures.length).assertEqual(1);
      expect(result.captures[0].id).assertEqual('k');
      expect(result.dropped).assertEqual(3);
    });

    it('drops broken entries and keeps the rest', 0, () => {
      const result: CaptureReadResult = read(`[null, 7, {"id":""}, ${one('')}]`);
      expect(result.captures.length).assertEqual(1);
      expect(result.dropped).assertEqual(3);
    });

    it('keeps only the fields of the model', 0, () => {
      const capture: Capture = read(`[${one(',"suggestion":{"kind":"event"},"demo":true,"eventId":5')}]`).captures[0];
      expect(JSON.stringify(capture)).assertEqual('{"id":"a","createdAt":1,"source":"photo","text":"x","status":"read"}');
    });

    it('reads a stored new capture as read, since captures are saved only after reading', 0, () => {
      expect(read('[{"id":"a","createdAt":1,"source":"photo","text":"x","status":"new"}]').captures[0].status)
        .assertEqual('read');
    });

    it('keeps a known recognition source and the gallery uri', 0, () => {
      const capture: Capture = read(`[${one(',"recognitionSource":"cloud","imageUri":"file://media/Photo/1/x.jpg"')}]`)
        .captures[0];
      expect(capture.recognitionSource).assertEqual('cloud');
      expect(capture.imageUri).assertEqual('file://media/Photo/1/x.jpg');
      expect(read(`[${one(',"recognitionSource":"satellite","imageUri":7')}]`).captures[0].recognitionSource)
        .assertUndefined();
    });
  });
}
