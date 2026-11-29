import launchTest from './Launch.test';
import localDateTimeTest from './LocalDateTime.test';

/**
 * Suites of the `conductor` track. Import each suite of this folder and call it here.
 */
export default function conductorSuites() {
  launchTest();
  localDateTimeTest();
}
