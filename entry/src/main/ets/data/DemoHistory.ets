import { Capture, CaptureSource, CaptureStatus, SuggestionKind } from '../model/Capture';

/**
 * The artificial history of a mock user. It stands in for what the phone would have
 * learned about a real person over several weeks, and exists only so that "unusual for
 * you" has something to be measured against in a demo.
 *
 * Every capture built here has `demo: true`. Nothing in this file touches storage: the
 * functions take a list and return a new one, and the caller saves it.
 */

/** Ids of history items start with this, so loading the history twice does not double it. */
export const DEMO_HISTORY_ID_PREFIX: string = 'demo-history-';

const DAY_MS: number = 24 * 60 * 60 * 1000;
const HOUR_MS: number = 60 * 60 * 1000;

/** One past item of the mock user, written compactly; `daysAgo` and `hour` place it in time. */
interface DemoItem {
  daysAgo: number;
  hour: number;
  source: CaptureSource;
  kind: SuggestionKind;
  title: string;
  location: string;
  text: string;
  /** 'added' means the user acted on it, 'dismissed' that they let it go. */
  status: CaptureStatus;
}

/**
 * The mock user goes to many events, writes notes, saves the odd social post, almost never
 * photographs a product, calls their mother and their flatmate back, and ignores unknown
 * numbers.
 */
const DEMO_ITEMS: DemoItem[] = [
  { daysAgo: 41, hour: 18, source: 'photo', kind: 'event', title: 'Jazz night at Unterfahrt', location: 'Unterfahrt, Munich', text: 'JAZZ NIGHT Unterfahrt Fri 20:30', status: 'added' },
  { daysAgo: 39, hour: 9, source: 'note', kind: 'note', title: 'Renew the library card', location: '', text: 'renew library card before it runs out', status: 'added' },
  { daysAgo: 38, hour: 19, source: 'call', kind: 'call', title: 'Call back Mum', location: '', text: 'Missed call from Mum', status: 'added' },
  { daysAgo: 37, hour: 13, source: 'screenshot', kind: 'event', title: 'Open-air cinema: Paterson', location: 'Olympiapark, Munich', text: 'Kino am Olympiasee PATERSON Sa 21:00', status: 'added' },
  { daysAgo: 36, hour: 11, source: 'call', kind: 'call', title: 'Call back unknown number', location: '', text: 'Missed call from an unknown number', status: 'dismissed' },
  { daysAgo: 35, hour: 20, source: 'screenshot', kind: 'social_post', title: 'Friend\'s post about a hiking route', location: '', text: 'Herzogstand loop, 4 h, start at Walchensee', status: 'dismissed' },
  { daysAgo: 34, hour: 17, source: 'photo', kind: 'event', title: 'Flea market at Theresienwiese', location: 'Theresienwiese, Munich', text: 'RIESENFLOHMARKT Theresienwiese Sa ab 7 Uhr', status: 'added' },
  { daysAgo: 33, hour: 8, source: 'note', kind: 'note', title: 'Buy a birthday present for Jonas', location: '', text: 'present for Jonas!! birthday on the 14th', status: 'added' },
  { daysAgo: 32, hour: 21, source: 'message', kind: 'message', title: 'Reply to Jonas', location: '', text: 'Unanswered message from Jonas: are you coming on Saturday?', status: 'added' },
  { daysAgo: 31, hour: 18, source: 'call', kind: 'call', title: 'Call back Mum', location: '', text: 'Missed call from Mum', status: 'added' },
  { daysAgo: 30, hour: 12, source: 'photo', kind: 'event', title: 'Student theatre: The Visit', location: 'TUM main campus', text: 'DER BESUCH DER ALTEN DAME Do 19:30 Audimax', status: 'dismissed' },
  { daysAgo: 29, hour: 10, source: 'note', kind: 'note', title: 'Hand in the lab report', location: '', text: 'lab report due friday noon', status: 'added' },
  { daysAgo: 27, hour: 16, source: 'screenshot', kind: 'event', title: 'Machine learning meetup', location: 'Werk1, Munich', text: 'Munich ML Meetup, Werk1, Tue 18:30', status: 'added' },
  { daysAgo: 26, hour: 14, source: 'call', kind: 'call', title: 'Call back unknown number', location: '', text: 'Missed call from an unknown number', status: 'dismissed' },
  { daysAgo: 25, hour: 19, source: 'photo', kind: 'event', title: 'Indie concert at Strom', location: 'Strom, Munich', text: 'LIVE: THE NOTWIST Strom Mi 20:00', status: 'added' },
  { daysAgo: 24, hour: 22, source: 'screenshot', kind: 'social_post', title: 'Post with a ramen place to try', location: 'Schwabing, Munich', text: 'best tonkotsu in town, Schwabing', status: 'dismissed' },
  { daysAgo: 23, hour: 9, source: 'note', kind: 'note', title: 'Book a dentist appointment', location: '', text: 'dentist!! call in the morning', status: 'dismissed' },
  { daysAgo: 22, hour: 18, source: 'call', kind: 'call', title: 'Call back Mum', location: '', text: 'Missed call from Mum', status: 'added' },
  { daysAgo: 21, hour: 15, source: 'photo', kind: 'event', title: 'Board game evening', location: 'Student union café', text: 'SPIELEABEND jeden Dienstag 19 Uhr', status: 'added' },
  { daysAgo: 20, hour: 20, source: 'message', kind: 'message', title: 'Reply to Jonas', location: '', text: 'Unanswered message from Jonas: can you bring the projector?', status: 'added' },
  { daysAgo: 19, hour: 11, source: 'photo', kind: 'product', title: 'Oat milk brand to try', location: '', text: 'HAFERDRINK Barista 1,5% Fett', status: 'dismissed' },
  { daysAgo: 18, hour: 17, source: 'screenshot', kind: 'event', title: 'Christmas market opening', location: 'Marienplatz, Munich', text: 'Christkindlmarkt Eröffnung Marienplatz 17 Uhr', status: 'added' },
  { daysAgo: 17, hour: 8, source: 'note', kind: 'note', title: 'Return the borrowed bike lock', location: '', text: 'give Lena her bike lock back', status: 'added' },
  { daysAgo: 16, hour: 19, source: 'call', kind: 'call', title: 'Call back Lena', location: '', text: 'Missed call from Lena', status: 'added' },
  { daysAgo: 15, hour: 13, source: 'call', kind: 'call', title: 'Call back unknown number', location: '', text: 'Missed call from an unknown number', status: 'dismissed' },
  { daysAgo: 14, hour: 18, source: 'photo', kind: 'event', title: 'Poetry slam', location: 'Substanz, Munich', text: 'POETRY SLAM Substanz So 20 Uhr', status: 'added' },
  { daysAgo: 12, hour: 21, source: 'screenshot', kind: 'social_post', title: 'Thread about a note-taking method', location: '', text: 'how I organise lecture notes, thread', status: 'dismissed' },
  { daysAgo: 11, hour: 18, source: 'call', kind: 'call', title: 'Call back Mum', location: '', text: 'Missed call from Mum', status: 'added' },
  { daysAgo: 10, hour: 10, source: 'note', kind: 'note', title: 'Register for the exam', location: '', text: 'exam registration closes on the 30th', status: 'added' },
  { daysAgo: 9, hour: 16, source: 'photo', kind: 'event', title: 'Climbing hall beginners\' course', location: 'Boulderwelt, Munich', text: 'EINSTEIGERKURS Boulderwelt Sa 10:00', status: 'dismissed' },
  { daysAgo: 8, hour: 20, source: 'message', kind: 'message', title: 'Reply to Jonas', location: '', text: 'Unanswered message from Jonas: lunch tomorrow?', status: 'dismissed' },
  { daysAgo: 7, hour: 19, source: 'call', kind: 'call', title: 'Call back Lena', location: '', text: 'Missed call from Lena', status: 'added' },
  { daysAgo: 6, hour: 12, source: 'screenshot', kind: 'event', title: 'Hackathon kick-off', location: 'TUM Garching', text: 'hackaTUM opening, Fri 17:00, Garching', status: 'added' },
  { daysAgo: 5, hour: 9, source: 'note', kind: 'note', title: 'Pay the semester fee', location: '', text: 'semester fee!!', status: 'added' },
  { daysAgo: 4, hour: 18, source: 'call', kind: 'call', title: 'Call back Mum', location: '', text: 'Missed call from Mum', status: 'added' },
  { daysAgo: 3, hour: 17, source: 'photo', kind: 'event', title: 'Choir concert', location: 'St. Lukas, Munich', text: 'ADVENTSKONZERT St. Lukas So 17 Uhr', status: 'added' },
  { daysAgo: 2, hour: 21, source: 'message', kind: 'message', title: 'Reply to Jonas', location: '', text: 'Unanswered message from Jonas: did you get the tickets?', status: 'added' }
];

function twoDigits(value: number): string {
  return value < 10 ? `0${value}` : `${value}`;
}

/** Device-local time written the way the contract writes dates: YYYY-MM-DDTHH:MM. */
function toLocalDateTime(millis: number): string {
  const date: Date = new Date(millis);
  return `${date.getFullYear()}-${twoDigits(date.getMonth() + 1)}-${twoDigits(date.getDate())}T` +
    `${twoDigits(date.getHours())}:${twoDigits(date.getMinutes())}`;
}

/** True only for artificial data. A capture without the flag is real. */
export function isDemo(capture: Capture): boolean {
  return capture.demo === true;
}

/**
 * Builds the mock user's history relative to `now` (epoch milliseconds), oldest first.
 * Every item is in the past, already digested, and marked as demo data.
 */
export function demoHistory(now: number): Capture[] {
  const history: Capture[] = [];
  for (let i = 0; i < DEMO_ITEMS.length; i++) {
    const item: DemoItem = DEMO_ITEMS[i];
    // The hour only spreads the items over the day; it is an offset, not a wall-clock time.
    const createdAt: number = now - item.daysAgo * DAY_MS + (item.hour - 12) * HOUR_MS;
    const capture: Capture = {
      id: `${DEMO_HISTORY_ID_PREFIX}${i + 1}`,
      createdAt: createdAt,
      source: item.source,
      text: item.text,
      status: item.status,
      demo: true,
      suggestion: {
        kind: item.kind,
        title: item.title,
        // A past event took place a few days after the mock user saved it.
        start: item.kind === 'event' ? toLocalDateTime(createdAt + 3 * DAY_MS) : '',
        end: '',
        location: item.location,
        summary: item.title,
        actionable: true,
        confidence: 'high'
      }
    };
    history.push(capture);
  }
  return history;
}

/**
 * Returns the given captures with the mock user's history added. Real captures are kept as
 * they are. Loading twice does not double the history: demo history that is already there
 * is replaced by a fresh copy.
 */
export function withDemoHistory(captures: Capture[], now: number): Capture[] {
  const kept: Capture[] = captures.filter((capture: Capture) =>
    !(isDemo(capture) && capture.id.startsWith(DEMO_HISTORY_ID_PREFIX)));
  return demoHistory(now).concat(kept);
}

/**
 * Returns the given captures without any demo data: the mock user's history and every
 * other capture marked `demo: true`. A capture is removed only because of that flag, never
 * because of its id, source or age, so a real capture is never taken along.
 */
export function withoutDemoData(captures: Capture[]): Capture[] {
  return captures.filter((capture: Capture) => !isDemo(capture));
}

/** How many of the given captures are demo data. */
export function demoCount(captures: Capture[]): number {
  return captures.filter((capture: Capture) => isDemo(capture)).length;
}
