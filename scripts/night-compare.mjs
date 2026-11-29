// The comparison rules of entry/src/test/understanding/fixtures/night/README.md, as plain
// functions, so they can be checked without the model: node --test scripts/

/** The importance band: low below 0.4, mid from 0.4 below 0.6, high from 0.6. */
export function band(importance) {
  if (importance < 0.4) return 'low';
  return importance < 0.6 ? 'mid' : 'high';
}

/**
 * What a capture became: 'none', or the strongest of its items (rule 1).
 * @returns {{ type: string, item?: object, importance: number }}
 */
export function becameOf(captureId, result) {
  const items = result.items.filter((item) => item.captureId === captureId);
  if (items.length === 0) return { type: 'none', importance: 0 };
  const strongest = items.reduce((a, b) => (b.importance > a.importance ? b : a));
  return { type: strongest.type, item: strongest, importance: strongest.importance };
}

/**
 * Applies rules 2 to 6 to one day.
 * @param {{ input: object, expect: object }} fixture
 * @param {{ items: object[], updates: object[] }} result the validated answer
 */
export function compareDay(fixture, result) {
  const checks = [];
  const add = (name, ok, detail) => checks.push({ name, ok, detail });
  const became = new Map();

  for (const [id, want] of Object.entries(fixture.expect.captures)) {
    const got = becameOf(id, result);
    became.set(id, got);
    const accepted = [want.type, ...(want.alsoAccepted ?? [])];
    const typeOk = accepted.includes(got.type);
    add(`${id}: type`, typeOk, `expected ${accepted.join(' or ')}, got ${got.type}`);
    if (!typeOk || got.type === 'none') continue;
    if (got.type === 'plan' && want.groups) {
      add(`${id}: group`, want.groups.includes(got.item.group),
        `expected ${want.groups.join(' or ')}, got ${got.item.group}`);
    }
    if (want.importance) {
      const b = band(got.importance);
      add(`${id}: importance`, want.importance.includes(b),
        `expected ${want.importance.join(' or ')}, got ${got.importance} (${b})`);
    }
  }

  for (const [a, b] of fixture.expect.above ?? []) {
    const ia = (became.get(a) ?? becameOf(a, result)).importance;
    const ib = (became.get(b) ?? becameOf(b, result)).importance;
    add(`${a} above ${b}`, ia > ib, `${a} ${ia}, ${b} ${ib}`);
  }

  for (const [id, bands] of Object.entries(fixture.expect.updates ?? {})) {
    const update = result.updates.find((u) => u.id === id);
    const value = update ? update.importance : (fixture.input.known.find((k) => k.id === id)?.rank ?? 0);
    add(`${id}: update`, bands.includes(band(value)),
      `expected ${bands.join(' or ')}, got ${value}${update ? '' : ' (not updated)'}`);
  }

  const passed = checks.filter((c) => c.ok).length;
  return { checks, passed, total: checks.length, ok: passed === checks.length };
}
