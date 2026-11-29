import { describe, expect, it } from '@ohos/hypium';
import { CallRecord } from '../../main/ets/model/Calls';
import { NightRequest, Suggestion } from '../../main/ets/model/Night';
import { NightAnswer, readNightAnswer } from '../../main/ets/services/understanding/NightAnswer';
import {
  buildNightBody, NIGHT_SCHEMA, NIGHT_SYSTEM_PROMPT, nightUserText
} from '../../main/ets/services/understanding/NightPrompt';

const MOM_CALL: CallRecord = {
  id: 'call-1', number: '+49 151 00000101', name: 'Mom', time: new Date(2026, 10, 29, 20, 0).getTime(),
  state: 'missed', direction: 'in', talkSeconds: 0, demo: true
};

const REQUEST: NightRequest = {
  now: '2026-11-29T22:00',
  day: {
    captures: [{ id: 'cap-1', source: 'photo', savedAt: '2026-11-29T12:00', text: 'THE PAPER LANTERNS FRI 11 DEC 20:00' }],
    calls: [MOM_CALL]
  },
  history: {
    texts: [{ day: '2026-11-28', source: 'screenshot', text: 'Bus 154', demo: true }],
    callers: [{ number: '+4915100000101', name: 'Mom', calls: 12, answered: 11, missed: 1, rejected: 0, lastCall: 0 }]
  }
};

interface Message {
  role: string;
  content: string;
}

interface FormatShape {
  strict: boolean;
  schema: Object;
}

interface TextShape {
  format: FormatShape;
}

interface Body {
  input: Message[];
  text: TextShape;
  store: boolean;
}

interface SentCall {
  id: string;
  caller: Record<string, Object> | null;
}

interface SentDay {
  calls: SentCall[];
}

interface Sent {
  now: string;
  today: SentDay;
}

function answer(items: string): string {
  const text: string = `{"suggestions":[${items}]}`;
  return '{"status":"completed","output":[{"type":"message","content":[{"type":"output_text","text":' +
    JSON.stringify(text) + '}]}]}';
}

function item(sourceId: string, unusual: number, start: string, query: string): string {
  return `{"source_id":${JSON.stringify(sourceId)},"title":"A title","why":"Never in your history.",` +
    `"unusual":${unusual},"start":${JSON.stringify(start)},"end":"","place":"","search_query":${JSON.stringify(query)}}`;
}

function read(raw: string): NightAnswer {
  return readNightAnswer(raw, REQUEST, '2026-11-29', (id: string) => `sug-${id}`);
}

export default function nightAnalysisTest() {
  describe('the night request', () => {
    it('sends the prompt, the strict schema and store false', 0, () => {
      const body: Body = JSON.parse(buildNightBody(REQUEST)) as Body;
      expect(body.input[0].content).assertEqual(NIGHT_SYSTEM_PROMPT);
      expect(body.text.format.strict).assertTrue();
      expect(JSON.stringify(body.text.format.schema)).assertEqual(NIGHT_SCHEMA);
      expect(body.store).assertFalse();
    });

    it('sends each call with its caller\'s stats, and no demo flags', 0, () => {
      const text: string = nightUserText(REQUEST);
      const sent: Sent = JSON.parse(text) as Sent;
      expect(sent.now).assertEqual('2026-11-29T22:00');
      expect(sent.today.calls[0].caller !== null).assertTrue();
      expect(text.includes('"demo"')).assertFalse();
      expect(text.includes('Bus 154')).assertTrue();
    });
  });

  describe('the night answer', () => {
    it('keeps a good suggestion and fills a call from the record', 0, () => {
      const result: NightAnswer = read(answer(`${item('cap-1', 0.9, '2026-12-11T20:00', 'The Paper Lanterns tickets')},` +
        item('call-1', 0.8, '', '')));
      expect(result.suggestions.length).assertEqual(2);
      const poster: Suggestion = result.suggestions[0];
      expect(poster.source).assertEqual('photo');
      expect(poster.start).assertEqual('2026-12-11T20:00');
      expect(poster.status).assertEqual('open');
      const call: Suggestion = result.suggestions[1];
      expect(call.source).assertEqual('call');
      expect(call.callNumber).assertEqual('+49 151 00000101');
      expect(call.callName).assertEqual('Mom');
      expect(call.demo).assertTrue();
    });

    it('drops an unknown id, a bad date and an unusual outside 0..1, not the whole answer', 0, () => {
      const result: NightAnswer = read(answer([item('nobody', 0.9, '', ''), item('cap-1', 1.5, '', ''),
        item('cap-1', 0.7, 'next friday', ''), item('call-1', 0.8, '', '')].join(',')));
      expect(result.suggestions.length).assertEqual(1);
      expect(result.dropped).assertEqual(3);
    });

    it('drops a URL from the search query but keeps the suggestion', 0, () => {
      const result: NightAnswer = read(answer(item('cap-1', 0.9, '', 'https://tickets.example/lanterns')));
      expect(result.suggestions[0].searchQuery).assertEqual('');
    });

    it('keeps one suggestion per source', 0, () => {
      expect(read(answer(`${item('cap-1', 0.9, '', '')},${item('cap-1', 0.8, '', '')}`)).suggestions.length).assertEqual(1);
    });

    it('throws when the answer is not the schema', 0, () => {
      let failed: boolean = false;
      try {
        read('{"status":"completed","output":[{"type":"message","content":[{"type":"output_text","text":"no"}]}]}');
      } catch (e) {
        failed = true;
      }
      expect(failed).assertTrue();
    });
  });
}
