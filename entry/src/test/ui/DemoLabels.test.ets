import { describe, expect, it } from '@ohos/hypium';
import { Capture, CaptureSource } from '../../main/ets/model/Capture';
import { demoHistory, withDemoHistory } from '../../main/ets/data/DemoHistory';
import { simulatedCaptures, withSimulatedCaptures } from '../../main/ets/services/actions/SimulatedContacts';
import { demoHistoryItems, demoLabel, inDemoMode, offeredSimulated, realCaptures } from '../../main/ets/components/DemoLabels';

const NOW: number = new Date(2026, 10, 28, 12, 0).getTime();

function capture(id: string, source: CaptureSource, demo: boolean): Capture {
  const result: Capture = { id: id, createdAt: NOW, source: source, text: 'x', status: 'new' };
  if (demo) {
    result.demo = true;
  }
  return result;
}

export default function demoLabelsTest() {
  describe('demoLabel', () => {
    it('gives a real capture no label', 0, () => {
      expect(demoLabel(capture('a', 'photo', false))).assertEqual('none');
    });

    it('labels the mock history as demo data', 0, () => {
      expect(demoLabel(demoHistory(NOW)[0])).assertEqual('demo');
    });

    it('labels the simulated source by call or message', 0, () => {
      const simulated: Capture[] = simulatedCaptures(NOW);
      const call: Capture | undefined = simulated.find((c: Capture) => c.source === 'call');
      const message: Capture | undefined = simulated.find((c: Capture) => c.source === 'message');
      expect(call !== undefined && demoLabel(call) === 'simulatedCall').assertTrue();
      expect(message !== undefined && demoLabel(message) === 'simulatedMessage').assertTrue();
    });

    it('labels past calls in the mock history as demo data, not as simulated', 0, () => {
      const pastCalls: Capture[] = demoHistory(NOW).filter((c: Capture) => c.source === 'call');
      expect(pastCalls.length > 0).assertTrue();
      expect(pastCalls.every((c: Capture) => demoLabel(c) === 'demo')).assertTrue();
    });

    it('labels every capture of the simulated source', 0, () => {
      const simulated: Capture[] = simulatedCaptures(NOW);
      expect(simulated.length > 0).assertTrue();
      expect(simulated.every((c: Capture) => demoLabel(c) !== 'none')).assertTrue();
    });
  });

  describe('demo mode', () => {
    it('is off without the mock history, even with simulated captures', 0, () => {
      expect(inDemoMode([capture('a', 'note', false)])).assertFalse();
      expect(inDemoMode(simulatedCaptures(NOW))).assertFalse();
    });

    it('is on once the mock history is loaded', 0, () => {
      expect(inDemoMode(withDemoHistory([capture('a', 'note', false)], NOW))).assertTrue();
    });

    it('lists the history newest first', 0, () => {
      const items: Capture[] = demoHistoryItems(withDemoHistory([], NOW));
      expect(items.length).assertEqual(demoHistory(NOW).length);
      for (let i = 1; i < items.length; i++) {
        expect(items[i - 1].createdAt >= items[i].createdAt).assertTrue();
      }
    });
  });

  describe('realCaptures', () => {
    it('keeps only what the user saved', 0, () => {
      const all: Capture[] = withDemoHistory([capture('a', 'note', false)], NOW).concat(simulatedCaptures(NOW));
      const real: Capture[] = realCaptures(all);
      expect(real.length).assertEqual(1);
      expect(real[0].id).assertEqual('a');
    });
  });

  describe('offeredSimulated', () => {
    it('counts what the simulated source brings on the first run', 0, () => {
      expect(offeredSimulated(withSimulatedCaptures([], NOW))).assertEqual(simulatedCaptures(NOW).length);
    });

    it('is zero on a second run after everything simulated was dismissed', 0, () => {
      const first: Capture[] = withSimulatedCaptures([], NOW);
      first.forEach((c: Capture) => {
        c.status = 'dismissed';
      });
      expect(offeredSimulated(withSimulatedCaptures(first, NOW))).assertEqual(0);
    });

    it('does not count real captures', 0, () => {
      const real: Capture = capture('a', 'note', false);
      real.status = 'digested';
      expect(offeredSimulated([real])).assertEqual(0);
    });
  });
}
