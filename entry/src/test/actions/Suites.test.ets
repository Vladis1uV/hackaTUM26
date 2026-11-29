import nightPlanTest from './NightPlan.test';
import callRulesTest from './CallRules.test';
import captureValidationTest from './CaptureValidation.test';
import galleryIngestTest from './GalleryIngest.test';
import historyTest from './History.test';
import inboxRecoveryTest from './InboxRecovery.test';
import imageKeeperTest from './ImageKeeper.test';

/**
 * Suites of the `actions` track. Import each suite of this folder and call it here.
 */
export default function actionsSuites() {
  callRulesTest();
  captureValidationTest();
  galleryIngestTest();
  historyTest();
  nightPlanTest();
  inboxRecoveryTest();
  imageKeeperTest();
}
