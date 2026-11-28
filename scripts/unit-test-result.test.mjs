// Checks of the verdict the unit-test runner draws from hvigor's result file.
// Run with: node --test scripts/unit-test-result.test.mjs

import assert from 'node:assert/strict';
import { test } from 'node:test';
import { judgeResults } from './unit-test-result.mjs';

function summary(total, failures, errors, passed, ignored) {
  return `Tests run: ${total}, Failure: ${failures}, Error: ${errors}, Pass: ${passed}, Ignore: ${ignored}\n`;
}

test('a run where every test passed is green', () => {
  const text = 'class=dates\ntest=reads a date\nresult=Success\n' + summary(1, 0, 0, 1, 0);
  assert.equal(judgeResults(text).ok, true);
});

test('passed tests next to ignored ones are still green', () => {
  assert.equal(judgeResults(summary(3, 0, 0, 2, 1)).ok, true);
});

test('a failed test is red and is named', () => {
  const text = 'class=dates\ntest=reads a date\nresult=Failure\n' + summary(2, 1, 0, 1, 0);
  const verdict = judgeResults(text);
  assert.equal(verdict.ok, false);
  assert.ok(verdict.lines.includes('FAILED dates > reads a date (Failure)'));
});

test('an error is red', () => {
  assert.equal(judgeResults(summary(2, 0, 1, 1, 0)).ok, false);
});

test('a run where every test was ignored is red', () => {
  const verdict = judgeResults(summary(1, 0, 0, 0, 1));
  assert.equal(verdict.ok, false);
  assert.ok(verdict.lines.some((line) => line.includes('no test passed')));
});

test('a run with no tests is red', () => {
  assert.equal(judgeResults(summary(0, 0, 0, 0, 0)).ok, false);
});

test('a result line that is not Success is red even when the summary claims no failure', () => {
  const text = 'class=dates\ntest=reads a date\nresult=Failure\n' + summary(1, 0, 0, 1, 0);
  assert.equal(judgeResults(text).ok, false);
});

test('a summary whose counts do not add up is red', () => {
  assert.equal(judgeResults(summary(5, 0, 0, 2, 0)).ok, false);
});

test('a file without a summary line is red', () => {
  assert.equal(judgeResults('class=dates\ntest=reads a date\nresult=Success\n').ok, false);
  assert.equal(judgeResults('').ok, false);
});
