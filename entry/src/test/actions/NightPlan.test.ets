import { describe, expect, it } from '@ohos/hypium';
import { Capture } from '../../main/ets/model/Capture';
import { CallRecord } from '../../main/ets/model/Calls';
import { Suggestion, UNUSUAL_THRESHOLD, WIDGET_LIMIT } from '../../main/ets/model/Night';
import { isEmptyNight, NightPlan, planNight } from '../../main/ets/services/actions/NightPlan';
import {
  closeSuggestion, shownSuggestions, widgetSuggestions, withNewSuggestions
} from '../../main/ets/data/SuggestionRules';

const NOW: number = new Date(2026, 10, 29, 22, 0).getTime();
const HOUR_MS: number = 60 * 60 * 1000;

function capture(id: string, hoursAgo: number, status: 'new' | 'read' | 'failed'): Capture {
  return { id: id, createdAt: NOW - hoursAgo * HOUR_MS, source: 'screenshot', text: `text ${id}`, status: status };
}

function call(id: string, hoursAgo: number, direction: 'in' | 'out' = 'in'): CallRecord {
  return {
    id: id, number: '+49 1', name: 'Mom', time: NOW - hoursAgo * HOUR_MS, state: 'missed', direction: direction,
    talkSeconds: 0, demo: false
  };
}

function suggestion(id: string, sourceId: string, unusual: number): Suggestion {
  return {
    id: id, sourceId: sourceId, source: 'photo', title: id, why: '', unusual: unusual, start: '', end: '', place: '',
    searchQuery: '', callNumber: '', callName: '', runDay: '2026-11-29', status: 'open', demo: false
  };
}

export default function nightPlanTest() {
  describe('planNight', () => {
    it('sends the read captures and the day\'s incoming calls not sent before', 0, () => {
      const plan: NightPlan = planNight([capture('a', 2, 'read'), capture('b', 3, 'failed'), capture('c', 4, 'read')],
        [call('k1', 1), call('k2', 30), call('k3', 2, 'out'), call('k4', 3)], [], ['c', 'k4'], NOW);
      expect(plan.request.day.captures.map((c) => c.id).join()).assertEqual('a');
      expect(plan.request.day.calls.map((c) => c.id).join()).assertEqual('k1');
      expect(plan.sentIds.sort().join()).assertEqual('a,k1');
    });

    it('puts what was sent before into the history, and builds caller stats from the other calls', 0, () => {
      const plan: NightPlan = planNight([capture('today', 2, 'read'), capture('older', 30, 'read')],
        [call('k1', 1), call('k2', 48)], [], ['older'], NOW);
      expect(plan.request.history.texts.map((t) => t.text).join()).assertEqual('text older');
      expect(plan.request.history.callers.length).assertEqual(1);
      expect(plan.request.history.callers[0].calls).assertEqual(1);
    });

    it('is empty when nothing new came in', 0, () => {
      expect(isEmptyNight(planNight([capture('a', 2, 'read')], [], [], ['a'], NOW))).assertTrue();
    });
  });

  describe('the suggestion rules', () => {
    it('shows open suggestions from the threshold, most unusual first; the widget the first three', 0, () => {
      const all: Suggestion[] = [suggestion('a', '1', 0.6), suggestion('b', '2', UNUSUAL_THRESHOLD - 0.1),
        suggestion('c', '3', 0.9), suggestion('d', '4', 0.7), suggestion('e', '5', 0.8)];
      all[3].status = 'dismissed';
      expect(shownSuggestions(all).map((s: Suggestion) => s.id).join()).assertEqual('c,e,a');
      expect(widgetSuggestions(all).length).assertEqual(Math.min(WIDGET_LIMIT, 3));
    });

    it('never stores a second suggestion for a source', 0, () => {
      const next: Suggestion[] = withNewSuggestions([suggestion('a', '1', 0.9)],
        [suggestion('b', '1', 0.8), suggestion('c', '2', 0.7)]);
      expect(next.map((s: Suggestion) => s.id).join()).assertEqual('a,c');
    });

    it('closes an open suggestion once; a status never goes back', 0, () => {
      const all: Suggestion[] = [suggestion('a', '1', 0.9)];
      expect(closeSuggestion(all, 'a', 'done')).assertTrue();
      expect(closeSuggestion(all, 'a', 'dismissed')).assertFalse();
      expect(all[0].status).assertEqual('done');
    });
  });
}
