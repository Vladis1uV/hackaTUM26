import nightAnalysisTest from './NightAnalysis.test';
import openAiProtocolTest from './OpenAiProtocol.test';
import oneRetryTest from './OneRetry.test';
import recognizerTest from './Recognizer.test';
import openAiVisionTest from './OpenAiVision.test';

/**
 * Suites of the `understanding` track. Import each suite of this folder and call it here.
 */
export default function understandingSuites() {
  openAiProtocolTest();
  oneRetryTest();
  recognizerTest();
  openAiVisionTest();
  nightAnalysisTest();
}
