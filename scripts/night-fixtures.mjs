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
//
// Exit code: 0 when every request was accepted and every answer was usable, even if some
// expectations were missed (that is a quality result, printed per day); 1 when a request
// failed or an answer was rejected by the app's validation; 2 for a setup problem.

import { readdirSync } from 'node:fs';
import { join } from 'node:path';
import { findTypescript, FIXTURES, loadProtocol, readFixture, runDays } from './night-run.mjs';

function stop(text, code) {
  console.error(`night-fixtures: ${text}`);
  process.exit(code);
}

const key = (process.env.OPENAI_API_KEY ?? '').trim();
if (key.length === 0) stop('set OPENAI_API_KEY in the environment.', 2);
const ts = findTypescript();
if (ts === undefined) stop('TypeScript from DevEco Studio not found; set DEVECO_HOME.', 2);

const wanted = process.argv.slice(2);
const files = readdirSync(FIXTURES).filter((f) => f.endsWith('.json')).sort()
  .filter((f) => wanted.length === 0 || wanted.includes(f.replace(/\.json$/, '')));
if (files.length === 0) stop('no fixture matched.', 2);

const protocol = await loadProtocol(ts);
console.log(`model ${protocol.openai.OPENAI_MODEL}, ${files.length} day(s), one request each\n`);
const { exitCode } = await runDays({ fixtures: files.map((f) => readFixture(join(FIXTURES, f))), key, protocol });
process.exit(exitCode);
