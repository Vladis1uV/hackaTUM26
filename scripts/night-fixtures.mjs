#!/usr/bin/env node
// Sends each night fixture to the OpenAI model with the request body the app builds, and
// compares the answers with the fixtures' expectations (rules in
// entry/src/test/understanding/fixtures/night/README.md).
//
// Usage: OPENAI_API_KEY=... node scripts/night-fixtures.mjs [day-id ...]
//
// The key is read from the environment only and never printed. The request body and the
// answer check are the app's own code: NightProtocol.ets and the files it imports are
// compiled for Node with the TypeScript compiler that ships with DevEco Studio (DEVECO_HOME,
// or the default location), into a temporary folder.

import { existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { tmpdir } from 'node:os';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { compareDay } from './night-compare.mjs';

const projectRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const ETS_ROOT = join(projectRoot, 'entry', 'src', 'main', 'ets');
const FIXTURES = join(projectRoot, 'entry', 'src', 'test', 'understanding', 'fixtures', 'night');
const ENTRY_FILES = ['services/understanding/NightProtocol.ets', 'services/understanding/OpenAiProtocol.ets'];

function stop(text, code = 1) {
  console.error(`night-fixtures: ${text}`);
  process.exit(code);
}

function typescript() {
  const homes = [process.env.DEVECO_HOME, '/Applications/DevEco-Studio.app/Contents'].filter(Boolean);
  for (const home of homes) {
    for (const dir of ['tools/hvigor/hvigor', 'tools/hvigor/hvigor-ohos-plugin', 'tools/ohpm']) {
      const pkg = join(home, dir, 'node_modules', 'typescript', 'package.json');
      if (existsSync(pkg)) return createRequire(pkg)('typescript');
    }
  }
  return stop('TypeScript from DevEco Studio not found; set DEVECO_HOME.', 2);
}

/** Compiles the .ets files reachable from ENTRY_FILES into `out` as .mjs, and returns `out`. */
function compileProtocol(ts) {
  const out = mkdtempSync(join(tmpdir(), 'night-protocol-'));
  const queue = [...ENTRY_FILES];
  const done = new Set();
  while (queue.length > 0) {
    const file = queue.shift();
    if (done.has(file)) continue;
    done.add(file);
    const source = readFileSync(join(ETS_ROOT, file), 'utf8');
    if (/from '@kit\./.test(source)) stop(`${file} imports a Kit and cannot run in Node.`, 2);
    const rewritten = source.replace(/from '(\.{1,2}\/[^']+)'/g, (match, spec) => {
      const target = relative(ETS_ROOT, resolve(dirname(join(ETS_ROOT, file)), spec)) + '.ets';
      queue.push(target);
      return `from '${spec}.mjs'`;
    });
    const js = ts.transpileModule(rewritten, {
      compilerOptions: { module: ts.ModuleKind.ESNext, target: ts.ScriptTarget.ES2022 },
    }).outputText;
    const target = join(out, file.replace(/\.ets$/, '.mjs'));
    mkdirSync(dirname(target), { recursive: true });
    writeFileSync(target, js);
  }
  return out;
}

const key = (process.env.OPENAI_API_KEY ?? '').trim();
if (key.length === 0) stop('set OPENAI_API_KEY in the environment.', 2);

const compiled = compileProtocol(typescript());
const night = await import(pathToFileURL(join(compiled, 'services/understanding/NightProtocol.mjs')).href);
const openai = await import(pathToFileURL(join(compiled, 'services/understanding/OpenAiProtocol.mjs')).href);

const wanted = process.argv.slice(2);
const files = readdirSync(FIXTURES).filter((f) => f.endsWith('.json')).sort()
  .filter((f) => wanted.length === 0 || wanted.includes(f.replace(/\.json$/, '')));
if (files.length === 0) stop('no fixture matched.');

console.log(`model ${openai.OPENAI_MODEL}, ${files.length} day(s), one request each\n`);
const summary = [];
let usage = { input: 0, output: 0 };
for (const file of files) {
  const fixture = JSON.parse(readFileSync(join(FIXTURES, file), 'utf8'));
  const body = night.buildNightBody(fixture.input);
  const started = Date.now();
  let status = 0;
  let raw = '';
  try {
    const response = await fetch(openai.OPENAI_ENDPOINT, {
      method: 'POST', headers: openai.openAiHeaders(key), body, signal: AbortSignal.timeout(180000),
    });
    status = response.status;
    raw = await response.text();
  } catch (e) {
    raw = String(e?.cause?.message ?? e?.message ?? e);
  }
  const seconds = (Date.now() - started) / 1000;
  const line = { day: fixture.id, seconds, status, accepted: status === 200 };
  if (status !== 200) {
    const reason = status === 0 ? raw : openai.describeOpenAiFailure(status, raw).message;
    console.log(`${fixture.id}: request FAILED (${status || 'network'}) after ${seconds.toFixed(1)} s: ${reason}`);
    summary.push({ ...line, error: reason });
    continue;
  }
  try {
    const parsed = JSON.parse(raw);
    usage.input += parsed.usage?.input_tokens ?? 0;
    usage.output += parsed.usage?.output_tokens ?? 0;
  } catch (e) {
    // The usage is only for the cost estimate.
  }
  let result;
  try {
    result = night.readNightResult(openai.readOpenAiOutputText(raw), fixture.input);
  } catch (e) {
    console.log(`${fixture.id}: answer REJECTED by the app's validation after ${seconds.toFixed(1)} s: ${e.message}`);
    summary.push({ ...line, error: e.message });
    continue;
  }
  const day = compareDay(fixture, result);
  console.log(`${fixture.id}: ${day.ok ? 'PASS' : 'FAIL'} ${day.passed}/${day.total} checks, ` +
    `${result.items.length} items, ${result.updates.length} updates, ${seconds.toFixed(1)} s`);
  for (const check of day.checks.filter((c) => !c.ok)) console.log(`   - ${check.name}: ${check.detail}`);
  summary.push({ ...line, passed: day.passed, total: day.total, ok: day.ok });
}

const accepted = summary.filter((s) => s.accepted).length;
const passedDays = summary.filter((s) => s.ok).length;
const times = summary.map((s) => s.seconds).sort((a, b) => a - b);
console.log(`\nrequests accepted: ${accepted}/${summary.length}; days passed: ${passedDays}/${summary.length}; ` +
  `median latency ${times[Math.floor(times.length / 2)].toFixed(1)} s; tokens in ${usage.input}, out ${usage.output}`);
process.exit(accepted === summary.length ? 0 : 1);
