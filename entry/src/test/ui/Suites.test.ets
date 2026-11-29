import keyFormatTest from './KeyFormat.test';
import feedFormatTest from './FeedFormat.test';

/**
 * Suites of the `ui` track. Import each suite of this folder and call it here.
 */
export default function uiSuites() {
  keyFormatTest();
  feedFormatTest();
}
