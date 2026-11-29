import { test } from 'node:test';
import assert from 'node:assert/strict';
import { join } from 'node:path';
import { findTypescript, FIXTURES, loadProtocol, readFixture, runDays } from './night-run.mjs';

// The runner is tested with the app's real protocol code, so it needs DevEco's TypeScript.
const ts = findTypescript();
const skip = ts === undefined ? 'DevEco Studio TypeScript not found' : false;
const fixture = readFixture(join(FIXTURES, 'day-5-quiet-day-noise.json'));

/** A fake fetch that answers every request with `status` and `body`. */
function answering(status, body) {
  return async () => ({ status, text: async () => body });
}

/** A Responses API answer whose output text is `answer`. */
function completed(answer) {
  return JSON.stringify({
    status: 'completed',
    output: [{ type: 'message', content: [{ type: 'output_text', text: answer }] }],
    usage: { input_tokens: 10, output_tokens: 5 },
  });
}

async function run(fetchImpl) {
  const lines = [];
  const result = await runDays({ fixtures: [fixture], key: 'test-key', protocol: await loadProtocol(ts), fetchImpl,
    log: (line) => lines.push(line) });
  return { ...result, lines };
}

test('a 200 without a usable answer fails the run', { skip }, async () => {
  const result = await run(answering(200, JSON.stringify({ status: 'completed', output: [] })));
  assert.equal(result.days[0].outcome, 'unusable');
  assert.equal(result.exitCode, 1);
  assert.match(result.lines.join('\n'), /usable answers: 0\/1/);
});

test('an answer that is not the night schema fails the run', { skip }, async () => {
  const result = await run(answering(200, completed('{"tasks": []}')));
  assert.equal(result.days[0].outcome, 'unusable');
  assert.equal(result.exitCode, 1);
});

test('a failed request fails the run', { skip }, async () => {
  const result = await run(answering(500, '{"error":{"message":"boom"}}'));
  assert.equal(result.days[0].outcome, 'failed');
  assert.equal(result.exitCode, 1);
});

test('a usable answer that misses expectations is a quality result, not a failure', { skip }, async () => {
  // Nothing is made from the dentist letter, which the fixture expects as a high task.
  const result = await run(answering(200, completed('{"items": [], "updates": []}')));
  assert.equal(result.days[0].outcome, 'compared');
  assert.equal(result.days[0].ok, false);
  assert.equal(result.exitCode, 0);
});

test('a matching answer passes', { skip }, async () => {
  const answer = JSON.stringify({
    items: [{ captureId: 'dentist-letter', type: 'task', group: 'other', title: 'Dentist', detail: '',
      start: '2026-12-09T08:30', importance: 0.9 }],
    updates: [],
  });
  const result = await run(answering(200, completed(answer)));
  assert.equal(result.days[0].ok, true);
  assert.equal(result.exitCode, 0);
});
