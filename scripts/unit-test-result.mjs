// Reads the result file that `hvigorw test` writes and decides whether the run counts as green.
// Kept apart from the runner so the decision can be checked without DevEco Studio:
// node --test scripts/unit-test-result.test.mjs

/**
 * @param {string} text contents of test_result.txt
 * @returns {{ ok: boolean, lines: string[] }} the verdict and the lines to print
 */
export function judgeResults(text) {
  const failed = [];
  let suite = '';
  let test = '';
  for (const line of text.split(/\r?\n/)) {
    if (line.startsWith('class=')) {
      suite = line.substring('class='.length);
    } else if (line.startsWith('test=')) {
      test = line.substring('test='.length);
    } else if (line.startsWith('result=') && line !== 'result=Success') {
      failed.push(`${suite} > ${test} (${line.substring('result='.length)})`);
    }
  }

  const summary = /Tests run: (\d+), Failure: (\d+), Error: (\d+), Pass: (\d+), Ignore: (\d+)/.exec(text);
  if (!summary) {
    return { ok: false, lines: ['the result file has no summary line; treating the run as failed.'] };
  }
  const [total, failures, errors, passed, ignored] = summary.slice(1).map(Number);
  const lines = [`${total} run, ${passed} passed, ${failures} failed, ${errors} errors, ${ignored} ignored`];
  for (const name of failed) {
    lines.push(`FAILED ${name}`);
  }

  let ok = failures === 0 && errors === 0 && failed.length === 0;
  if (total === 0) {
    lines.push('no test ran.');
    ok = false;
  } else if (passed === 0) {
    // Every case was ignored or otherwise not passed: no assertion was executed.
    lines.push('no test passed, so nothing was actually checked.');
    ok = false;
  } else if (passed + failures + errors + ignored !== total) {
    lines.push('the counts in the summary do not add up; treating the run as failed.');
    ok = false;
  }
  return { ok, lines };
}
