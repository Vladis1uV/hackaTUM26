import digestFormatTest from './DigestFormat.test';
import demoLabelsTest from './DemoLabels.test';
import itemFormatTest from './ItemFormat.test';
import feedFormatTest from './FeedFormat.test';

/**
 * Suites of the `ui` track. Import each suite of this folder and call it here.
 */
export default function uiSuites() {
  digestFormatTest();
  demoLabelsTest();
  itemFormatTest();
  feedFormatTest();
}
