import { test } from 'node:test';
import assert from 'node:assert/strict';
import { band, becameOf, compareDay } from './night-compare.mjs';

const FIXTURE = {
  input: { known: [{ id: 'k1', type: 'task', title: 'Tax', rank: 0.4 }] },
  expect: {
    captures: {
      game: { type: 'plan', groups: ['games'], importance: ['high'] },
      recipe: { type: 'plan', alsoAccepted: ['none'], groups: ['cooking'], importance: ['low'] },
      advert: { type: 'none' },
    },
    above: [['game', 'recipe']],
    updates: { k1: ['mid', 'high'] },
  },
};

const item = (captureId, type, group, importance) => ({ captureId, type, group, title: 't', detail: '', start: '', importance });

test('band follows the README edges', () => {
  assert.equal(band(0.39), 'low');
  assert.equal(band(0.4), 'mid');
  assert.equal(band(0.59), 'mid');
  assert.equal(band(0.6), 'high');
});

test('becameOf takes the strongest item, or none', () => {
  const result = { items: [item('a', 'task', 'other', 0.3), item('a', 'plan', 'films', 0.7)], updates: [] };
  assert.equal(becameOf('a', result).type, 'plan');
  assert.equal(becameOf('b', result).type, 'none');
  assert.equal(becameOf('b', result).importance, 0);
});

test('a matching answer passes every check', () => {
  const result = { items: [item('game', 'plan', 'games', 0.8), item('recipe', 'plan', 'cooking', 0.2)], updates: [] };
  const day = compareDay(FIXTURE, result);
  assert.equal(day.ok, true);
  // game: type, group, importance; recipe: type, group, importance; advert: type; one order; one update.
  assert.equal(day.total, 9);
});

test('a dropped capture counts as 0 in the order, and an alsoAccepted none is fine', () => {
  const result = { items: [item('game', 'plan', 'games', 0.8)], updates: [{ id: 'k1', importance: 0.7 }] };
  const day = compareDay(FIXTURE, result);
  assert.equal(day.ok, true);
  assert.equal(day.total, 7);
});

test('wrong type, group, band, order and update are reported', () => {
  const result = {
    items: [item('game', 'plan', 'films', 0.5), item('recipe', 'plan', 'cooking', 0.3), item('advert', 'task', 'other', 0.9)],
    updates: [{ id: 'k1', importance: 0.1 }],
  };
  const failed = compareDay(FIXTURE, result).checks.filter((c) => !c.ok).map((c) => c.name);
  assert.deepEqual(failed, ['game: group', 'game: importance', 'advert: type', 'k1: update']);
});

test('a known item without an update is checked at its old rank', () => {
  const day = compareDay({ input: FIXTURE.input, expect: { captures: {}, updates: { k1: ['high'] } } }, { items: [], updates: [] });
  assert.equal(day.ok, false);
  assert.match(day.checks[0].detail, /not updated/);
});
