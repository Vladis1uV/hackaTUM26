import { describe, expect, it } from '@ohos/hypium';
import { Capture, CAPTURE_SOURCES, Suggestion, SUGGESTION_KINDS } from '../../main/ets/model/Capture';
import { readCaptures } from '../../main/ets/data/CaptureValidation';
import { demoHistory, withDemoHistory, withoutDemoData } from '../../main/ets/data/DemoHistory';
import { NO_PRECEDENT_SCORE, scoreFollowUp } from '../../main/ets/services/actions/FollowUp';
import {
  applyRarity,
  RarityScore,
  scoreFinding,
  standsOut,
  unusualFirst
} from '../../main/ets/services/actions/Rarity';
import {
  SIMULATED_ID_PREFIX,
  simulatedCaptures,
  withSimulatedCaptures
} from '../../main/ets/services/actions/SimulatedContacts';
import { captureOf, suggestionOf } from './TestCaptures';

const NOW: number = new Date(2026, 10, 28, 22, 0).getTime();

function byTitle(captures: Capture[], title: string): Capture {
  return captures.filter((capture: Capture) => capture.suggestion?.title === title)[0];
}

/** `followed` accepted and `skipped` dismissed earlier calls with the given title. */
function earlierCalls(title: string, followed: number, skipped: number): Capture[] {
  const calls: Capture[] = [];
  for (let i = 0; i < followed + skipped; i++) {
    const call: Capture = captureOf(`${title}-${i}`, 1000 + i, 'call', i < followed ? 'added' : 'dismissed', 'call');
    (call.suggestion as Suggestion).title = title;
    calls.push(call);
  }
  return calls;
}

export default function simulatedContactsTest() {
  describe('simulatedCaptures', () => {
    it('marks every capture as simulated demo data from the call or message source', 0, () => {
      const captures: Capture[] = simulatedCaptures(NOW);
      expect(captures.length).assertEqual(3);
      for (let i = 0; i < captures.length; i++) {
        expect(captures[i].demo).assertEqual(true);
        expect(captures[i].id.startsWith(SIMULATED_ID_PREFIX)).assertTrue();
        expect(captures[i].source === 'call' || captures[i].source === 'message').assertTrue();
        expect(captures[i].text.indexOf('(simulated)') >= 0).assertTrue();
      }
    });

    it('comes in the shape the digest shows: understood, with a matching kind', 0, () => {
      const captures: Capture[] = simulatedCaptures(NOW);
      for (let i = 0; i < captures.length; i++) {
        const suggestion: Suggestion = captures[i].suggestion as Suggestion;
        expect(captures[i].status).assertEqual('digested');
        expect(CAPTURE_SOURCES.includes(captures[i].source)).assertTrue();
        expect(SUGGESTION_KINDS.includes(suggestion.kind)).assertTrue();
        expect(suggestion.kind === captures[i].source).assertTrue();
        expect(suggestion.actionable).assertTrue();
        expect(suggestion.title.length > 0 && suggestion.summary.length > 0).assertTrue();
        expect(suggestion.rarity).assertUndefined();
      }
    });

    it('lies in the recent past, after the whole mock history', 0, () => {
      const captures: Capture[] = simulatedCaptures(NOW);
      const history: Capture[] = demoHistory(NOW);
      const latestHistory: number = history[history.length - 1].createdAt;
      for (let i = 0; i < captures.length; i++) {
        expect(captures[i].createdAt < NOW && captures[i].createdAt > latestHistory).assertTrue();
      }
    });

    it('survives being written to the inbox file and read back', 0, () => {
      const captures: Capture[] = simulatedCaptures(NOW);
      const reread: Capture[] = readCaptures(JSON.parse(JSON.stringify(captures)) as Object).captures;
      expect(JSON.stringify(reread)).assertEqual(JSON.stringify(captures));
    });
  });

  describe('withSimulatedCaptures', () => {
    it('adds the simulated captures and keeps everything else', 0, () => {
      const real: Capture = captureOf('real', NOW - 5, 'note', 'new');
      const result: Capture[] = withSimulatedCaptures([real], NOW);
      expect(result.length).assertEqual(4);
      expect(result[0].id).assertEqual('real');
    });

    it('does not double them when called twice', 0, () => {
      const once: Capture[] = withSimulatedCaptures(demoHistory(NOW), NOW);
      const twice: Capture[] = withSimulatedCaptures(once, NOW + 60000);
      expect(twice.length).assertEqual(once.length);
    });

    it('does not offer again what the user already decided', 0, () => {
      const first: Capture[] = withSimulatedCaptures([], NOW);
      byTitle(first, 'Call back Mum').status = 'added';
      byTitle(first, 'Call back unknown number').status = 'dismissed';
      const second: Capture[] = withSimulatedCaptures(first, NOW + 60000);
      expect(second.length).assertEqual(3);
      expect(byTitle(second, 'Call back Mum').status).assertEqual('added');
      expect(byTitle(second, 'Call back unknown number').status).assertEqual('dismissed');
      expect(byTitle(second, 'Reply to Jonas').status).assertEqual('digested');
    });

    it('keeps a real capture whose id looks simulated', 0, () => {
      const lookalike: Capture = captureOf(`${SIMULATED_ID_PREFIX}1`, NOW - 5, 'call', 'digested', 'call');
      const result: Capture[] = withSimulatedCaptures([lookalike], NOW);
      expect(result.filter((capture: Capture) => capture.demo !== true).length).assertEqual(1);
    });

    it('is removed together with the rest of the demo data', 0, () => {
      const real: Capture = captureOf('real', NOW - 5, 'note', 'new');
      const all: Capture[] = withSimulatedCaptures(withDemoHistory([real], NOW), NOW);
      const cleaned: Capture[] = withoutDemoData(all);
      expect(cleaned.length).assertEqual(1);
      expect(cleaned[0].id).assertEqual('real');
    });
  });

  describe('scoreFollowUp', () => {
    it('finds a call from someone the user always calls back worth a reminder', 0, () => {
      const result: RarityScore = scoreFollowUp(suggestionOf('call', 'Call back Mum'), earlierCalls('Call back Mum', 5, 0));
      expect(result.score).assertEqual(1);
      expect(result.reason).assertEqual('Worth a reminder: you followed up 5 of the 5 times this came up before.');
      expect(standsOut(result.score)).assertTrue();
    });

    it('finds a call the user never returns not worth one', 0, () => {
      const result: RarityScore =
        scoreFollowUp(suggestionOf('call', 'Call back unknown number'), earlierCalls('Call back unknown number', 0, 3));
      expect(result.score).assertEqual(0);
      expect(result.reason).assertEqual('Probably fine to skip: you followed up 0 of the 3 times this came up before.');
      expect(standsOut(result.score)).assertFalse();
    });

    it('scores a mixed record by its share', 0, () => {
      const result: RarityScore = scoreFollowUp(suggestionOf('call', 'Call back Lena'), earlierCalls('Call back Lena', 3, 1));
      expect(result.score).assertEqual(0.75);
      expect(result.reason).assertEqual('Worth a reminder: you followed up 3 of the 4 times this came up before.');
    });

    it('words a single earlier time without a share', 0, () => {
      expect(scoreFollowUp(suggestionOf('call', 'x'), earlierCalls('x', 1, 0)).reason)
        .assertEqual('Worth a reminder: you followed up the one time this came up before.');
      expect(scoreFollowUp(suggestionOf('call', 'x'), earlierCalls('x', 0, 1)).reason)
        .assertEqual('Probably fine to skip: you did not follow up the one time this came up before.');
    });

    it('is neutral about a contact it has not seen', 0, () => {
      const result: RarityScore = scoreFollowUp(suggestionOf('call', 'Call back Dr. Weber'), earlierCalls('Call back Mum', 5, 0));
      expect(result.score).assertEqual(NO_PRECEDENT_SCORE);
      expect(result.reason).assertEqual('No earlier call like this to compare with.');
      expect(scoreFollowUp(suggestionOf('message', 'Reply to Ana'), []).reason)
        .assertEqual('No earlier message like this to compare with.');
    });

    it('compares titles without regard to case and outer spaces', 0, () => {
      expect(scoreFollowUp(suggestionOf('call', '  call back MUM '), earlierCalls('Call back Mum', 2, 0)).score)
        .assertEqual(1);
    });

    it('does not count another kind with the same title, or an undecided item', 0, () => {
      const history: Capture[] = earlierCalls('Reply to Jonas', 4, 0);
      const undecided: Capture = captureOf('undecided', 2000, 'message', 'digested', 'message');
      (undecided.suggestion as Suggestion).title = 'Reply to Jonas';
      history.push(undecided);
      // Four accepted *calls* and one message still waiting: no decided message to learn from.
      expect(scoreFollowUp(suggestionOf('message', 'Reply to Jonas'), history).score).assertEqual(NO_PRECEDENT_SCORE);
    });
  });

  describe('simulated contacts against the mock user', () => {
    it('scores the missed call from Mum as worth a reminder', 0, () => {
      const call: Capture = byTitle(simulatedCaptures(NOW), 'Call back Mum');
      const result: RarityScore = scoreFinding(call.suggestion as Suggestion, demoHistory(NOW));
      expect(result.score).assertEqual(1);
      expect(result.reason).assertEqual('Worth a reminder: you followed up 5 of the 5 times this came up before.');
      expect(standsOut(result.score)).assertTrue();
    });

    it('scores the call from an unknown number as fine to skip', 0, () => {
      const call: Capture = byTitle(simulatedCaptures(NOW), 'Call back unknown number');
      const result: RarityScore = scoreFinding(call.suggestion as Suggestion, demoHistory(NOW));
      expect(result.score).assertEqual(0);
      expect(standsOut(result.score)).assertFalse();
    });

    it('scores the message from Jonas by the three of four he got answered', 0, () => {
      const message: Capture = byTitle(simulatedCaptures(NOW), 'Reply to Jonas');
      const result: RarityScore = scoreFinding(message.suggestion as Suggestion, demoHistory(NOW));
      expect(result.score).assertEqual(0.75);
    });

    it('still scores other kinds by how uncommon they are', 0, () => {
      expect(scoreFinding(suggestionOf('event', 'Concert'), demoHistory(NOW)).score).assertEqual(0);
    });

    it('corrects the scores when the history is loaded after the calls were scored', 0, () => {
      // Scored with no history: every contact is new, all three look the same.
      const before: Capture[] = withSimulatedCaptures([], NOW);
      expect(applyRarity(before)).assertEqual(3);
      expect((byTitle(before, 'Call back Mum').suggestion as Suggestion).rarity).assertEqual(NO_PRECEDENT_SCORE);
      expect((byTitle(before, 'Call back unknown number').suggestion as Suggestion).rarity)
        .assertEqual(NO_PRECEDENT_SCORE);

      const after: Capture[] = withDemoHistory(before, NOW);
      expect(applyRarity(after)).assertEqual(3);
      expect((byTitle(after.filter((capture: Capture) => capture.status === 'digested'), 'Call back Mum')
        .suggestion as Suggestion).rarity).assertEqual(1);
      const order: string[] = unusualFirst(after.filter((capture: Capture) => capture.status === 'digested'))
        .map((capture: Capture) => (capture.suggestion as Suggestion).title);
      expect(order.join(' > ')).assertEqual('Call back Mum > Reply to Jonas > Call back unknown number');
    });

    it('fills the scores in one pass and puts Mum above the unknown number', 0, () => {
      const all: Capture[] = withSimulatedCaptures(demoHistory(NOW), NOW);
      expect(applyRarity(all)).assertEqual(3);
      const order: string[] = unusualFirst(all.filter((capture: Capture) => capture.status === 'digested'))
        .map((capture: Capture) => (capture.suggestion as Suggestion).title);
      expect(order.join(' > ')).assertEqual('Call back Mum > Reply to Jonas > Call back unknown number');
    });
  });
}
