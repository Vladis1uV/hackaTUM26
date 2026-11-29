import captureValidationTest from './CaptureValidation.test';
import demoHistoryTest from './DemoHistory.test';
import digestNoticeTest from './DigestNotice.test';
import inboxRecoveryTest from './InboxRecovery.test';
import itemValidationTest from './ItemValidation.test';
import nightServiceTest from './NightService.test';
import rankingTest from './Ranking.test';
import rarityTest from './Rarity.test';
import simulatedContactsTest from './SimulatedContacts.test';

/**
 * Suites of the `actions` track. Import each suite of this folder and call it here.
 */
export default function actionsSuites() {
  captureValidationTest();
  demoHistoryTest();
  digestNoticeTest();
  inboxRecoveryTest();
  itemValidationTest();
  nightServiceTest();
  rankingTest();
  rarityTest();
  simulatedContactsTest();
}
