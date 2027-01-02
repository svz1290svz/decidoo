import assert from 'node:assert/strict';
import test from 'node:test';
import { GLOBAL_PILOT_CITIES, getGlobalPilotCity } from './global-pilot.js';

test('global pilot contains eleven unique city and country entries', () => {
  assert.equal(GLOBAL_PILOT_CITIES.length, 11);
  assert.equal(new Set(GLOBAL_PILOT_CITIES.map((city) => city.slug)).size, 11);
  assert.equal(new Set(GLOBAL_PILOT_CITIES.map((city) => city.countryCode)).size, 11);
});

test('every international city remains uncollected until verified data is imported', () => {
  for (const city of GLOBAL_PILOT_CITIES) {
    assert.equal(city.dataStatus, 'NOT_COLLECTED');
    assert.ok(city.locale.length > 0);
    assert.ok(city.currency.length > 0);
    assert.ok(city.timezone.length > 0);
    assert.ok(city.localization.mealPeriodLabels.length > 0);
    assert.ok(city.localization.cuisineExamples.length > 0);
  }
});

test('Tokyo and Dubai have locale-specific labels and can be looked up by slug', () => {
  assert.equal(getGlobalPilotCity('tokyo')?.locale, 'ja-JP');
  assert.equal(getGlobalPilotCity('dubai')?.currency, 'AED');
});
