import answerParserTest from './AnswerParser.test';
import fixturesTest from './Fixtures.test';
import nightProtocolTest from './NightProtocol.test';
import oneRetryTest from './OneRetry.test';
import openAiProtocolTest from './OpenAiProtocol.test';
import openAiVisionTest from './OpenAiVision.test';
import recognizerTest from './Recognizer.test';

/**
 * Suites of the `understanding` track. Import each suite of this folder and call it here.
 */
export default function understandingSuites() {
  answerParserTest();
  fixturesTest();
  openAiProtocolTest();
  oneRetryTest();
  nightProtocolTest();
  recognizerTest();
  openAiVisionTest();
}
