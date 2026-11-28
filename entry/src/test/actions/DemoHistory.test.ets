import { describe, expect, it } from '@ohos/hypium';
import { Capture, CAPTURE_SOURCES, isLocalDateTime, Suggestion, SUGGESTION_KINDS } from '../../main/ets/model/Capture';
import { readCaptures } from '../../main/ets/data/CaptureValidation';
import {
  DEMO_HISTORY_ID_PREFIX,
  demoCount,
  demoHistory,
  isDemo,
  withDemoHistory,
  withoutDemoData
} from '../../main/ets/data/DemoHistory';
import { understood } from '../../main/ets/services/actions/Rarity';
import { captureOf } from './TestCaptures';

const NOW: number = new Date(2026, 10, 28, 12, 0).getTime();

function ids(captures: Capture[]): string {
  return captures.map((capture: Capture) => capture.id).join(',');
}

/** Real captures, including ones that look like demo data in every way except the flag. */
function realCaptures(): Capture[] {
  const lookalike: Capture = captureOf(`${DEMO_HISTORY_ID_PREFIX}1`, NOW - 1000, 'call', 'added', 'call');
  const flaggedFalse: Capture = captureOf('real-false', NOW - 500, 'note', 'new');
  flaggedFalse.demo = false;
  return [captureOf('real-photo', NOW - 3000, 'photo', 'digested', 'event'),
    captureOf('real-note', NOW - 2000, 'note', 'new'), lookalike, flaggedFalse];
}

export default function demoHistoryTest() {
  describe('demoHistory', () => {
    it('marks every item as demo data', 0, () => {
      const history: Capture[] = demoHistory(NOW);
      expect(history.length > 30).assertTrue();
      expect(demoCount(history)).assertEqual(history.length);
      for (let i = 0; i < history.length; i++) {
        expect(history[i].demo).assertEqual(true);
        expect(history[i].id.startsWith(DEMO_HISTORY_ID_PREFIX)).assertTrue();
      }
    });

    it('lies entirely in the past, oldest first, with unique ids', 0, () => {
      const history: Capture[] = demoHistory(NOW);
      const seen: Set<string> = new Set();
      for (let i = 0; i < history.length; i++) {
        expect(history[i].createdAt < NOW).assertTrue();
        if (i > 0) {
          expect(history[i].createdAt > history[i - 1].createdAt).assertTrue();
        }
        seen.add(history[i].id);
      }
      expect(seen.size).assertEqual(history.length);
    });

    it('holds only values the contract allows, already understood', 0, () => {
      const history: Capture[] = demoHistory(NOW);
      expect(understood(history).length).assertEqual(history.length);
      for (let i = 0; i < history.length; i++) {
        const suggestion: Suggestion = history[i].suggestion as Suggestion;
        expect(CAPTURE_SOURCES.includes(history[i].source)).assertTrue();
        expect(SUGGESTION_KINDS.includes(suggestion.kind)).assertTrue();
        expect(suggestion.title.length > 0).assertTrue();
        expect(suggestion.start.length === 0 || isLocalDateTime(suggestion.start)).assertTrue();
        expect(suggestion.kind !== 'event' || isLocalDateTime(suggestion.start)).assertTrue();
      }
    });

    it('survives being written to the inbox file and read back', 0, () => {
      const history: Capture[] = demoHistory(NOW);
      const reread: Capture[] = readCaptures(JSON.parse(JSON.stringify(history)) as Object).captures;
      expect(reread.length).assertEqual(history.length);
      expect(demoCount(reread)).assertEqual(history.length);
      expect(ids(reread)).assertEqual(ids(history));
    });

    it('is the same for the same moment', 0, () => {
      expect(JSON.stringify(demoHistory(NOW))).assertEqual(JSON.stringify(demoHistory(NOW)));
    });
  });

  describe('withDemoHistory', () => {
    it('adds the history and keeps every real capture', 0, () => {
      const real: Capture[] = realCaptures();
      const loaded: Capture[] = withDemoHistory(real, NOW);
      expect(loaded.length).assertEqual(real.length + demoHistory(NOW).length);
      expect(ids(loaded.filter((capture: Capture) => !isDemo(capture)))).assertEqual(ids(real));
    });

    it('does not double the history when loaded twice', 0, () => {
      const once: Capture[] = withDemoHistory(realCaptures(), NOW);
      const twice: Capture[] = withDemoHistory(once, NOW + 60000);
      expect(twice.length).assertEqual(once.length);
      expect(demoCount(twice)).assertEqual(demoHistory(NOW).length);
    });

    it('does not change the list it was given', 0, () => {
      const real: Capture[] = realCaptures();
      withDemoHistory(real, NOW);
      expect(real.length).assertEqual(4);
    });

    it('keeps other demo data, such as simulated calls, when the history is reloaded', 0, () => {
      const simulated: Capture = captureOf('sim-call-1', NOW - 100, 'call', 'digested', 'call');
      simulated.demo = true;
      const loaded: Capture[] = withDemoHistory([simulated], NOW);
      expect(loaded.filter((capture: Capture) => capture.id === 'sim-call-1').length).assertEqual(1);
    });
  });

  describe('withoutDemoData', () => {
    it('removes the history and leaves exactly the real captures', 0, () => {
      const real: Capture[] = realCaptures();
      const cleaned: Capture[] = withoutDemoData(withDemoHistory(real, NOW));
      expect(ids(cleaned)).assertEqual(ids(real));
      expect(demoCount(cleaned)).assertEqual(0);
    });

    it('keeps a real capture whose id looks like a history id', 0, () => {
      const cleaned: Capture[] = withoutDemoData(withDemoHistory(realCaptures(), NOW));
      expect(cleaned.filter((capture: Capture) => capture.id === `${DEMO_HISTORY_ID_PREFIX}1`).length).assertEqual(1);
    });

    it('keeps a capture whose flag is false or absent', 0, () => {
      const cleaned: Capture[] = withoutDemoData(realCaptures());
      expect(cleaned.length).assertEqual(4);
    });

    it('removes every other capture marked as demo data too', 0, () => {
      const simulated: Capture = captureOf('sim-call-1', NOW - 100, 'call', 'digested', 'call');
      simulated.demo = true;
      const cleaned: Capture[] = withoutDemoData(realCaptures().concat([simulated]));
      expect(cleaned.length).assertEqual(4);
    });

    it('still removes exactly the demo data after a round trip through the inbox file', 0, () => {
      const real: Capture[] = realCaptures();
      const stored: string = JSON.stringify(withDemoHistory(real, NOW));
      const cleaned: Capture[] = withoutDemoData(readCaptures(JSON.parse(stored) as Object).captures);
      expect(ids(cleaned)).assertEqual(ids(real));
    });
  });
}
