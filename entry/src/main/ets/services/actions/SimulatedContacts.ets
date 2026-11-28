import { Capture, CaptureSource, SuggestionKind } from '../../model/Capture';

/**
 * A simulated source of missed calls and unanswered messages.
 *
 * An ordinary app cannot read the call log or the messages (both are behind restricted
 * permissions), so this source returns built-in sample data instead. It reads nothing from
 * the device, imports no Kit and needs no permission. Every capture it returns has
 * `demo: true`.
 *
 * The captures come already understood (`digested`, with a suggestion): the sample data
 * was written by us, so there is nothing for the cloud model to work out, and the digest
 * shows them next to the real findings without a network call.
 */

/** Ids of simulated captures start with this, so producing them twice does not double them. */
export const SIMULATED_ID_PREFIX: string = 'demo-simulated-';

const MINUTE_MS: number = 60 * 1000;

interface SimulatedItem {
  minutesAgo: number;
  source: CaptureSource;
  kind: SuggestionKind;
  /** Must match the titles in the mock user's history for the follow-up rule to find them. */
  title: string;
  text: string;
  summary: string;
}

const SIMULATED_ITEMS: SimulatedItem[] = [
  {
    minutesAgo: 190, source: 'call', kind: 'call', title: 'Call back Mum',
    text: 'Missed call from Mum (simulated)', summary: 'Mum called this evening and you did not pick up.'
  },
  {
    minutesAgo: 150, source: 'call', kind: 'call', title: 'Call back unknown number',
    text: 'Missed call from an unknown number (simulated)', summary: 'An unknown number called once and left no message.'
  },
  {
    minutesAgo: 95, source: 'message', kind: 'message', title: 'Reply to Jonas',
    text: 'Unanswered message from Jonas: are we still on for Sunday? (simulated)',
    summary: 'Jonas asked whether Sunday is still on and has no answer yet.'
  }
];

/**
 * Builds the simulated missed calls and unanswered messages of today, relative to `now`
 * (epoch milliseconds), oldest first.
 */
export function simulatedCaptures(now: number): Capture[] {
  const captures: Capture[] = [];
  for (let i = 0; i < SIMULATED_ITEMS.length; i++) {
    const item: SimulatedItem = SIMULATED_ITEMS[i];
    const capture: Capture = {
      id: `${SIMULATED_ID_PREFIX}${i + 1}`,
      createdAt: now - item.minutesAgo * MINUTE_MS,
      source: item.source,
      text: item.text,
      status: 'digested',
      demo: true,
      suggestion: {
        kind: item.kind,
        title: item.title,
        start: '',
        end: '',
        location: '',
        summary: item.summary,
        actionable: true,
        confidence: 'high'
      }
    };
    captures.push(capture);
  }
  return captures;
}

/**
 * Returns the given captures with today's simulated calls and messages added. Everything
 * else is kept. Simulated captures that are still undecided are replaced by a fresh copy,
 * so calling this twice does not double them; one the user already accepted or dismissed
 * is kept as it is and not offered again.
 */
export function withSimulatedCaptures(captures: Capture[], now: number): Capture[] {
  const decided: Set<string> = new Set();
  const kept: Capture[] = [];
  for (let i = 0; i < captures.length; i++) {
    const capture: Capture = captures[i];
    const simulated: boolean = capture.demo === true && capture.id.startsWith(SIMULATED_ID_PREFIX);
    if (simulated && capture.status !== 'added' && capture.status !== 'dismissed') {
      continue;
    }
    if (simulated) {
      decided.add(capture.id);
    }
    kept.push(capture);
  }
  const fresh: Capture[] = simulatedCaptures(now).filter((capture: Capture) => !decided.has(capture.id));
  return kept.concat(fresh);
}
