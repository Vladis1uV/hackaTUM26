import { describe, expect, it } from '@ohos/hypium';
import { Capture, Suggestion } from '../../main/ets/model/Capture';
import { demoHistory, withDemoHistory, withoutDemoData } from '../../main/ets/data/DemoHistory';
import {
  applyRarity,
  historyOf,
  RarityScore,
  scoreRarity,
  standsOut,
  unusualFirst
} from '../../main/ets/services/actions/Rarity';
import { captureOf, pastOf, suggestionOf } from './TestCaptures';

const NOW: number = new Date(2026, 10, 28, 12, 0).getTime();

/** Ten events, five notes, one product: events are the favourite kind. */
function sampleHistory(): Capture[] {
  return pastOf('event', 10, 'event', 1000).concat(pastOf('note', 5, 'note', 2000), pastOf('product', 1, 'product', 3000));
}

export default function rarityTest() {
  describe('scoreRarity', () => {
    it('scores the kind the user saves most as usual', 0, () => {
      const result: RarityScore = scoreRarity(suggestionOf('event', 'Concert'), sampleHistory());
      expect(result.score).assertEqual(0);
      expect(result.reason).assertEqual('Usual for you: 10 of your 16 saved items were events.');
      expect(standsOut(result.score)).assertFalse();
    });

    it('scores a kind the user has never saved as rare', 0, () => {
      const result: RarityScore = scoreRarity(suggestionOf('social_post', 'A post'), sampleHistory());
      expect(result.score).assertEqual(1);
      expect(result.reason).assertEqual('Unusual for you: the first social post among 16 saved items.');
      expect(standsOut(result.score)).assertTrue();
    });

    it('scores a kind saved once as nearly rare, with a singular reason', 0, () => {
      const result: RarityScore = scoreRarity(suggestionOf('product', 'A label'), sampleHistory());
      expect(result.score).assertEqual(0.9);
      expect(result.reason).assertEqual('Unusual for you: only 1 of your 16 saved items was a product.');
    });

    it('scores a kind saved half as often as the favourite at the threshold', 0, () => {
      const result: RarityScore = scoreRarity(suggestionOf('note', 'A note'), sampleHistory());
      expect(result.score).assertEqual(0.5);
      expect(standsOut(result.score)).assertTrue();
      expect(result.reason).assertEqual('Unusual for you: only 5 of your 16 saved items were notes.');
    });

    it('always returns a score between 0 and 1 and a one-line reason', 0, () => {
      const history: Capture[] = demoHistory(NOW);
      const kinds: Suggestion[] = [suggestionOf('event', 'a'), suggestionOf('product', 'a'),
        suggestionOf('social_post', 'a'), suggestionOf('note', 'a'), suggestionOf('call', 'a'),
        suggestionOf('message', 'a'), suggestionOf('other', 'a')];
      for (let i = 0; i < kinds.length; i++) {
        const result: RarityScore = scoreRarity(kinds[i], history);
        expect(result.score >= 0 && result.score <= 1).assertTrue();
        expect(result.reason.length > 0 && result.reason.indexOf('\n') < 0).assertTrue();
      }
    });

    it('does not call anything unusual while the history is too short', 0, () => {
      const result: RarityScore = scoreRarity(suggestionOf('product', 'A label'), pastOf('event', 4, 'event', 1000));
      expect(result.score).assertEqual(0);
      expect(result.reason).assertEqual('Not enough history yet to say what is unusual for you.');
      expect(scoreRarity(suggestionOf('product', 'A label'), []).score).assertEqual(0);
    });

    it('ignores history items that were never understood', 0, () => {
      const history: Capture[] = sampleHistory();
      // Twenty captures still waiting or failed, without a suggestion: they say nothing about habits.
      for (let i = 0; i < 20; i++) {
        history.push(captureOf(`waiting-${i}`, 4000 + i, 'photo', i % 2 === 0 ? 'new' : 'failed'));
      }
      expect(scoreRarity(suggestionOf('event', 'Concert'), history).reason)
        .assertEqual('Usual for you: 10 of your 16 saved items were events.');
    });

    it('finds a product rare and an event usual against the mock user', 0, () => {
      const history: Capture[] = demoHistory(NOW);
      const product: RarityScore = scoreRarity(suggestionOf('product', 'A label'), history);
      const event: RarityScore = scoreRarity(suggestionOf('event', 'Concert'), history);
      expect(standsOut(product.score)).assertTrue();
      expect(standsOut(event.score)).assertFalse();
      expect(product.score > event.score).assertTrue();
    });
  });

  describe('historyOf', () => {
    it('leaves out the capture itself and everything saved after it', 0, () => {
      const all: Capture[] = pastOf('event', 3, 'event', 100);
      const middle: Capture = all[1];
      const history: Capture[] = historyOf(middle, all);
      expect(history.length).assertEqual(1);
      expect(history[0].id).assertEqual('event-1');
    });
  });

  describe('applyRarity', () => {
    it('scores freshly digested captures and leaves the others alone', 0, () => {
      const all: Capture[] = sampleHistory();
      const fresh: Capture = captureOf('fresh', 9000, 'photo', 'digested', 'product');
      const waiting: Capture = captureOf('waiting', 9001, 'photo', 'new');
      all.push(fresh);
      all.push(waiting);

      expect(applyRarity(all)).assertEqual(1);
      expect((fresh.suggestion as Suggestion).rarity).assertEqual(0.9);
      expect((fresh.suggestion as Suggestion).rarityReason)
        .assertEqual('Unusual for you: only 1 of your 16 saved items was a product.');
      // History items the user already acted on keep no score.
      expect((all[0].suggestion as Suggestion).rarity).assertUndefined();
      expect(waiting.suggestion).assertUndefined();
    });

    it('gives the same score again when nothing changed', 0, () => {
      const all: Capture[] = sampleHistory();
      const fresh: Capture = captureOf('fresh', 9000, 'photo', 'digested', 'product');
      all.push(fresh);
      expect(applyRarity(all)).assertEqual(1);
      expect(applyRarity(all)).assertEqual(0);
      expect((fresh.suggestion as Suggestion).rarity).assertEqual(0.9);
    });

    it('scores again when the history is loaded after the first score', 0, () => {
      const fresh: Capture = captureOf('fresh', NOW, 'photo', 'digested', 'product');
      // Scored before any history exists: nothing to compare with.
      expect(applyRarity([fresh])).assertEqual(1);
      expect((fresh.suggestion as Suggestion).rarity).assertEqual(0);
      expect((fresh.suggestion as Suggestion).rarityReason)
        .assertEqual('Not enough history yet to say what is unusual for you.');

      const withHistory: Capture[] = withDemoHistory([fresh], NOW);
      expect(applyRarity(withHistory)).assertEqual(1);
      expect((fresh.suggestion as Suggestion).rarity).assertEqual(0.92);
      expect((fresh.suggestion as Suggestion).rarityReason)
        .assertEqual('Unusual for you: only 1 of your 37 saved items was a product.');
    });

    it('scores again when the history is removed, so no reason refers to data that is gone', 0, () => {
      const fresh: Capture = captureOf('fresh', NOW, 'photo', 'digested', 'product');
      const withHistory: Capture[] = withDemoHistory([fresh], NOW);
      applyRarity(withHistory);
      expect((fresh.suggestion as Suggestion).rarity).assertEqual(0.92);

      const cleaned: Capture[] = withoutDemoData(withHistory);
      expect(applyRarity(cleaned)).assertEqual(1);
      expect((fresh.suggestion as Suggestion).rarity).assertEqual(0);
      expect((fresh.suggestion as Suggestion).rarityReason)
        .assertEqual('Not enough history yet to say what is unusual for you.');
    });

    it('replaces a score that was stored by an earlier run', 0, () => {
      const all: Capture[] = sampleHistory();
      const fresh: Capture = captureOf('fresh', 9000, 'photo', 'digested', 'product');
      (fresh.suggestion as Suggestion).rarity = 0.1;
      (fresh.suggestion as Suggestion).rarityReason = 'stale';
      all.push(fresh);
      expect(applyRarity(all)).assertEqual(1);
      expect((fresh.suggestion as Suggestion).rarity).assertEqual(0.9);
    });

    it('never scores history items or captures the user already decided on', 0, () => {
      const all: Capture[] = demoHistory(NOW);
      const decided: Capture = captureOf('decided', NOW, 'photo', 'added', 'product');
      all.push(decided);
      expect(applyRarity(all)).assertEqual(0);
      expect(applyRarity(all)).assertEqual(0);
      expect((decided.suggestion as Suggestion).rarity).assertUndefined();
      expect((all[0].suggestion as Suggestion).rarity).assertUndefined();
    });

    it('does not let a later capture change an earlier score', 0, () => {
      const all: Capture[] = sampleHistory();
      const first: Capture = captureOf('first', 9000, 'photo', 'digested', 'social_post');
      const second: Capture = captureOf('second', 9001, 'photo', 'digested', 'social_post');
      all.push(first);
      all.push(second);
      applyRarity(all);
      // The first post is the first ever; the second one has the first as history.
      expect((first.suggestion as Suggestion).rarity).assertEqual(1);
      expect((second.suggestion as Suggestion).rarity).assertEqual(0.9);
    });
  });

  describe('unusualFirst', () => {
    it('puts the rarest first, unscored last, and newer before older among equals', 0, () => {
      const usual: Capture = captureOf('usual', 1, 'photo', 'digested', 'event');
      (usual.suggestion as Suggestion).rarity = 0;
      const rare: Capture = captureOf('rare', 2, 'photo', 'digested', 'product');
      (rare.suggestion as Suggestion).rarity = 0.9;
      const rareNewer: Capture = captureOf('rare-newer', 3, 'photo', 'digested', 'product');
      (rareNewer.suggestion as Suggestion).rarity = 0.9;
      const unscored: Capture = captureOf('unscored', 4, 'photo', 'new');
      const input: Capture[] = [usual, unscored, rare, rareNewer];

      const sorted: Capture[] = unusualFirst(input);
      expect(sorted.map((capture: Capture) => capture.id).join(','))
        .assertEqual('rare-newer,rare,usual,unscored');
      // The caller's list is not reordered.
      expect(input[0].id).assertEqual('usual');
    });
  });
}
