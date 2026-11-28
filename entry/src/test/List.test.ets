import actionsSuites from './actions/Suites.test';
import conductorSuites from './conductor/Suites.test';
import uiSuites from './ui/Suites.test';
import understandingSuites from './understanding/Suites.test';

/**
 * Entry point of the local unit tests. It only calls one function per track, so a track
 * adds a suite by editing its own `<track>/Suites.test.ets` and never this file.
 */
export default function testsuite() {
  conductorSuites();
  uiSuites();
  understandingSuites();
  actionsSuites();
}
