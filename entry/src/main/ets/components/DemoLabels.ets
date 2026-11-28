import { Capture } from '../model/Capture';
import { DEMO_HISTORY_ID_PREFIX, isDemo } from '../data/DemoHistory';
import { SIMULATED_ID_PREFIX } from '../services/actions/SimulatedContacts';

/**
 * Which "not real" label a capture carries on screen:
 * - 'simulatedCall', 'simulatedMessage': today's items from the simulated call and message source;
 * - 'demo': any other artificial data, such as the mock user's history (past calls included);
 * - 'none': a real capture.
 */
export type DemoLabel = 'none' | 'demo' | 'simulatedCall' | 'simulatedMessage';

export function demoLabel(capture: Capture): DemoLabel {
  if (!isDemo(capture)) {
    return 'none';
  }
  if (capture.id.startsWith(SIMULATED_ID_PREFIX)) {
    return capture.source === 'message' ? 'simulatedMessage' : 'simulatedCall';
  }
  return 'demo';
}

/** Demo mode is on while the mock user's history is loaded. */
export function inDemoMode(captures: Capture[]): boolean {
  return captures.some((capture: Capture) => isDemo(capture) && capture.id.startsWith(DEMO_HISTORY_ID_PREFIX));
}

/** The mock user's history, newest first, for showing it labelled as demo data. */
export function demoHistoryItems(captures: Capture[]): Capture[] {
  return captures
    .filter((capture: Capture) => isDemo(capture) && capture.id.startsWith(DEMO_HISTORY_ID_PREFIX))
    .sort((a: Capture, b: Capture) => b.createdAt - a.createdAt);
}

/** What the Today list shows: only what the user saved, never demo or simulated data. */
export function realCaptures(captures: Capture[]): Capture[] {
  return captures.filter((capture: Capture) => !isDemo(capture));
}

/**
 * How many simulated calls and messages are waiting in the digest, not yet accepted or
 * dismissed. After a run this says whether the simulated source brought anything: one the
 * user already dismissed is kept dismissed and not offered again.
 */
export function offeredSimulated(captures: Capture[]): number {
  return captures.filter((capture: Capture) => isDemo(capture) && capture.id.startsWith(SIMULATED_ID_PREFIX) &&
    capture.status === 'digested').length;
}
