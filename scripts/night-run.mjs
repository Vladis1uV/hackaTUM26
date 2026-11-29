// The night-fixture runner without its command line, so its verdicts can be tested offline
// with a fake fetch: node --test scripts/

import { existsSync, mkdirSync, mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { tmpdir } from 'node:os';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { compareDay } from './night-compare.mjs';

const projectRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const ETS_ROOT = join(projectRoot, 'entry', 'src', 'main', 'ets');
export const FIXTURES = join(projectRoot, 'entry', 'src', 'test', 'understanding', 'fixtures', 'night');
const ENTRY_FILES = ['services/understanding/NightProtocol.ets', 'services/understanding/OpenAiProtocol.ets'];

/** The TypeScript compiler that ships with DevEco Studio, or undefined. */
export function findTypescript(home = process.env.DEVECO_HOME) {
  const homes = [home, '/Applications/DevEco-Studio.app/Contents'].filter(Boolean);
  for (const h of homes) {
    for (const dir of ['tools/hvigor/hvigor', 'tools/hvigor/hvigor-ohos-plugin', 'tools/ohpm']) {
      const pkg = join(h, dir, 'node_modules', 'typescript', 'package.json');
      if (existsSync(pkg)) return createRequire(pkg)('typescript');
    }
  }
  return undefined;
}

/**
 * Compiles NightProtocol.ets, OpenAiProtocol.ets and what they import for Node, and loads
 * them: the request body and the answer check are the app's own code.
 */
export async function loadProtocol(ts) {
  const out = mkdtempSync(join(tmpdir(), 'night-protocol-'));
  const queue = [...ENTRY_FILES];
  const done = new Set();
  while (queue.length > 0) {
    const file = queue.shift();
    if (done.has(file)) continue;
    done.add(file);
    const source = readFileSync(join(ETS_ROOT, file), 'utf8');
    if (/from '@kit\./.test(source)) throw new Error(`${file} imports a Kit and cannot run in Node.`);
    const rewritten = source.replace(/from '(\.{1,2}\/[^']+)'/g, (match, spec) => {
      queue.push(relative(ETS_ROOT, resolve(dirname(join(ETS_ROOT, file)), spec)) + '.ets');
      return `from '${spec}.mjs'`;
    });
    const js = ts.transpileModule(rewritten, {
      compilerOptions: { module: ts.ModuleKind.ESNext, target: ts.ScriptTarget.ES2022 },
    }).outputText;
    const target = join(out, file.replace(/\.ets$/, '.mjs'));
    mkdirSync(dirname(target), { recursive: true });
    writeFileSync(target, js);
  }
  const night = await import(pathToFileURL(join(out, 'services/understanding/NightProtocol.mjs')).href);
  const openai = await import(pathToFileURL(join(out, 'services/understanding/OpenAiProtocol.mjs')).href);
  return { night, openai };
}

/**
 * Sends each fixture day and judges the answers. Each day ends as one of:
 * - `failed`: the request failed (network or a non-200 status);
 * - `unusable`: a 200 whose answer the app's own validation rejects;
 * - `compared`: a usable answer, compared with the fixture (`ok` says whether every check passed).
 *
 * `exitCode` is 1 when any day is `failed` or `unusable`, because then the app's request or
 * answer contract is broken. A usable answer that misses an expectation is a quality result
 * and leaves it 0.
 */
export async function runDays({ fixtures, key, protocol, fetchImpl = fetch, log = console.log }) {
  const { night, openai } = protocol;
  const days = [];
  const usage = { input: 0, output: 0 };
  for (const fixture of fixtures) {
    const body = night.buildNightBody(fixture.input);
    const started = Date.now();
    let status = 0;
    let raw = '';
    try {
      const response = await fetchImpl(openai.OPENAI_ENDPOINT, {
        method: 'POST', headers: openai.openAiHeaders(key), body, signal: AbortSignal.timeout(180000),
      });
      status = response.status;
      raw = await response.text();
    } catch (e) {
      raw = String(e?.cause?.message ?? e?.message ?? e);
    }
    const seconds = (Date.now() - started) / 1000;
    const base = { day: fixture.id, seconds, status };
    if (status !== 200) {
      const reason = status === 0 ? raw : openai.describeOpenAiFailure(status, raw).message;
      log(`${fixture.id}: request FAILED (${status || 'network'}) after ${seconds.toFixed(1)} s: ${reason}`);
      days.push({ ...base, outcome: 'failed', error: reason });
      continue;
    }
    try {
      const parsed = JSON.parse(raw);
      usage.input += parsed.usage?.input_tokens ?? 0;
      usage.output += parsed.usage?.output_tokens ?? 0;
    } catch (e) {
      // The usage is only for the cost estimate; the answer check below reports bad JSON.
    }
    let result;
    try {
      result = night.readNightResult(openai.readOpenAiOutputText(raw), fixture.input);
    } catch (e) {
      log(`${fixture.id}: answer UNUSABLE, rejected by the app's validation after ${seconds.toFixed(1)} s: ${e.message}`);
      days.push({ ...base, outcome: 'unusable', error: e.message });
      continue;
    }
    const day = compareDay(fixture, result);
    log(`${fixture.id}: ${day.ok ? 'PASS' : 'FAIL'} ${day.passed}/${day.total} checks, ` +
      `${result.items.length} items, ${result.updates.length} updates, ${seconds.toFixed(1)} s`);
    for (const check of day.checks.filter((c) => !c.ok)) log(`   - ${check.name}: ${check.detail}`);
    days.push({ ...base, outcome: 'compared', passed: day.passed, total: day.total, ok: day.ok });
  }

  const count = (outcome) => days.filter((d) => d.outcome === outcome).length;
  const usable = count('compared');
  const times = days.map((d) => d.seconds).sort((a, b) => a - b);
  const median = times.length > 0 ? times[Math.floor(times.length / 2)] : 0;
  log(`\nrequests accepted: ${days.length - count('failed')}/${days.length}; usable answers: ${usable}/${days.length}; ` +
    `days passed: ${days.filter((d) => d.ok).length}/${days.length}; median latency ${median.toFixed(1)} s; ` +
    `tokens in ${usage.input}, out ${usage.output}`);
  const exitCode = count('failed') + count('unusable') > 0 ? 1 : 0;
  return { days, usage, exitCode };
}

export function readFixture(path) {
  return JSON.parse(readFileSync(path, 'utf8'));
}
