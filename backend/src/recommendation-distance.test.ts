import assert from 'node:assert/strict';
import test from 'node:test';
import { isWithinDistanceLimit } from './recommendation-distance.js';

test('distance filter allows every result when no maximum is configured', () => {
  assert.equal(isWithinDistanceLimit(null, undefined), true);
  assert.equal(isWithinDistanceLimit(42, undefined), true);
});

test('distance filter includes results at or inside the configured radius', () => {
  assert.equal(isWithinDistanceLimit(5, 5), true);
  assert.equal(isWithinDistanceLimit(4.9, 5), true);
});

test('distance filter excludes results outside the configured radius', () => {
  assert.equal(isWithinDistanceLimit(5.1, 5), false);
});

test('distance filter does not treat an unknown distance as nearby', () => {
  assert.equal(isWithinDistanceLimit(null, 5), false);
});
