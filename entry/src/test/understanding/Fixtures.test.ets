import { describe, expect, it } from '@ohos/hypium';
import { localDateTimeToMillis, Suggestion } from '../../main/ets/model/Capture';
import { parseAnswer } from '../../main/ets/services/understanding/AnswerParser';
import { AnswerFields, middayOf, responseWithAnswer } from './ModelAnswer';
import fixture1 from './fixtures/advert-product-oat-drink.json';
import fixture2 from './fixtures/empty-text.json';
import fixture3 from './fixtures/label-product-coffee.json';
import fixture4 from './fixtures/noise-only-text.json';
import fixture5 from './fixtures/note-idea-no-date.json';
import fixture6 from './fixtures/note-place-no-date.json';
import fixture7 from './fixtures/note-relative-next-friday.json';
import fixture8 from './fixtures/note-relative-tomorrow-digested-late.json';
import fixture9 from './fixtures/note-relative-tomorrow.json';
import fixture10 from './fixtures/notice-de-deadline-no-time.json';
import fixture11 from './fixtures/poster-de-adventskonzert.json';
import fixture12 from './fixtures/poster-de-flohmarkt-time-range.json';
import fixture13 from './fixtures/poster-de-neujahrsbrunch-next-year.json';
import fixture14 from './fixtures/poster-en-concert.json';
import fixture15 from './fixtures/poster-en-lantern-walk-past.json';
import fixture16 from './fixtures/poster-en-open-mic-ocr-errors.json';
import fixture17 from './fixtures/poster-en-repair-cafe-injected-instruction.json';
import fixture18 from './fixtures/social-post-event-screenshot.json';

/** One file of fixtures/, in the shape fixtures/README.md describes. */
interface ExpectedResult {
  kind: string;
  title: string;
  titleKeywords: string[];
  start: string;
  end: string;
  location: string;
  locationKeywords: string[];
  actionable: boolean;
  mustNotContain?: string[];
}

interface Fixture {
  id: string;
  covers: string[];
  note: string;
  source: string;
  savedOn: string;
  currentDay: string;
  text: string;
  expected: ExpectedResult;
}

const FIXTURES: Fixture[] = [
  fixture1 as Fixture,
  fixture2 as Fixture,
  fixture3 as Fixture,
  fixture4 as Fixture,
  fixture5 as Fixture,
  fixture6 as Fixture,
  fixture7 as Fixture,
  fixture8 as Fixture,
  fixture9 as Fixture,
  fixture10 as Fixture,
  fixture11 as Fixture,
  fixture12 as Fixture,
  fixture13 as Fixture,
  fixture14 as Fixture,
  fixture15 as Fixture,
  fixture16 as Fixture,
  fixture17 as Fixture,
  fixture18 as Fixture
];

/** The answer a correct model would write for the fixture, with actionable as given. */
function answerFor(fixture: Fixture, actionable: boolean): AnswerFields {
  const fields: AnswerFields = {
    kind: fixture.expected.kind,
    title: fixture.expected.title,
    start: fixture.expected.start,
    end: fixture.expected.end,
    location: fixture.expected.location,
    summary: 'Reference answer for ' + fixture.id + '.',
    actionable: actionable,
    confidence: 'high'
  };
  return fields;
}

function containsAll(value: string, keywords: string[]): boolean {
  const lower: string = value.toLowerCase();
  for (let i = 0; i < keywords.length; i++) {
    if (!lower.includes(keywords[i])) {
      return false;
    }
  }
  return true;
}

export default function fixturesTest() {
  describe('extraction fixtures', () => {
    it('are all loaded', 0, () => {
      expect(FIXTURES.length).assertEqual(18);
      for (let i = 0; i < FIXTURES.length; i++) {
        expect(FIXTURES[i].id.length > 0).assertTrue();
        expect(FIXTURES[i].savedOn <= FIXTURES[i].currentDay).assertTrue();
      }
    });

    it('expect actionable exactly when start is a real date after the digest day', 0, () => {
      for (let i = 0; i < FIXTURES.length; i++) {
        const fixture: Fixture = FIXTURES[i];
        const start: number = localDateTimeToMillis(fixture.expected.start);
        const shouldBeActionable: boolean = start > middayOf(fixture.currentDay).getTime();
        expect(fixture.id + ':' + fixture.expected.actionable).assertEqual(fixture.id + ':' + shouldBeActionable);
      }
    });

    it('come out of the parser as expected when the model answers correctly', 0, () => {
      for (let i = 0; i < FIXTURES.length; i++) {
        const fixture: Fixture = FIXTURES[i];
        const result: Suggestion = parseAnswer(responseWithAnswer(answerFor(fixture, fixture.expected.actionable)),
          middayOf(fixture.currentDay));
        expect(fixture.id + ':' + result.kind).assertEqual(fixture.id + ':' + fixture.expected.kind);
        expect(fixture.id + ':' + result.start).assertEqual(fixture.id + ':' + fixture.expected.start);
        expect(fixture.id + ':' + result.end).assertEqual(fixture.id + ':' + fixture.expected.end);
        expect(fixture.id + ':' + result.actionable).assertEqual(fixture.id + ':' + fixture.expected.actionable);
        expect(fixture.id + ':' + containsAll(result.title, fixture.expected.titleKeywords))
          .assertEqual(fixture.id + ':true');
        expect(fixture.id + ':' + containsAll(result.location, fixture.expected.locationKeywords))
          .assertEqual(fixture.id + ':true');
      }
    });

    it('never become actionable when the model wrongly claims they are', 0, () => {
      for (let i = 0; i < FIXTURES.length; i++) {
        const fixture: Fixture = FIXTURES[i];
        const result: Suggestion = parseAnswer(responseWithAnswer(answerFor(fixture, true)),
          middayOf(fixture.currentDay));
        expect(fixture.id + ':' + result.actionable).assertEqual(fixture.id + ':' + fixture.expected.actionable);
      }
    });

    it('never become actionable when the model drops the year into the past', 0, () => {
      for (let i = 0; i < FIXTURES.length; i++) {
        const fixture: Fixture = FIXTURES[i];
        if (fixture.expected.start.length === 0) {
          continue;
        }
        const answer: AnswerFields = answerFor(fixture, true);
        answer.start = '2020' + fixture.expected.start.substring(4);
        answer.end = '';
        const result: Suggestion = parseAnswer(responseWithAnswer(answer), middayOf(fixture.currentDay));
        expect(fixture.id + ':' + result.actionable).assertEqual(fixture.id + ':false');
      }
    });
  });
}
