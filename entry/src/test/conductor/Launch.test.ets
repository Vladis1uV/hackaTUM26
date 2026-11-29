import { describe, expect, it } from '@ohos/hypium';
import { OPEN_MORNING, OPEN_SCREEN_PARAM, requestedScreen, screenOfRequest } from '../../main/ets/model/Launch';

export default function launchTest() {
  describe('requestedScreen', () => {
    it('reads the Morning request from want parameters', 0, () => {
      const parameters: Record<string, Object> = {};
      parameters[OPEN_SCREEN_PARAM] = OPEN_MORNING;
      expect(requestedScreen(parameters)).assertEqual(OPEN_MORNING);
    });

    it('ignores no parameters, other parameters and unknown screens', 0, () => {
      expect(requestedScreen(undefined)).assertEqual('');
      const other: Record<string, Object> = {};
      other['ohos.aafwk.param.callerUid'] = 20010042;
      expect(requestedScreen(other)).assertEqual('');
      const unknown: Record<string, Object> = {};
      unknown[OPEN_SCREEN_PARAM] = 'settings';
      expect(requestedScreen(unknown)).assertEqual('');
      const notText: Record<string, Object> = {};
      notText[OPEN_SCREEN_PARAM] = 1;
      expect(requestedScreen(notText)).assertEqual('');
    });
  });

  describe('screenOfRequest', () => {
    it('reads the screen from a stored request', 0, () => {
      expect(screenOfRequest(`${OPEN_MORNING}|1795907494910`)).assertEqual(OPEN_MORNING);
    });

    it('treats empty, absent and unknown requests as none', 0, () => {
      expect(screenOfRequest('')).assertEqual('');
      expect(screenOfRequest(undefined)).assertEqual('');
      expect(screenOfRequest('plans|1')).assertEqual('');
    });
  });
}
