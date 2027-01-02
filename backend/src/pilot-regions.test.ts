import assert from 'node:assert/strict';
import test from 'node:test';
import { PILOT_CITIES, getPilotCity } from './pilot-regions.js';

test('pilot catalog contains exactly 30 unique metropolitan cities', () => {
  assert.equal(PILOT_CITIES.length, 30);
  assert.equal(new Set(PILOT_CITIES.map((city) => city.slug)).size, 30);
  assert.equal(new Set(PILOT_CITIES.map((city) => city.plateCode)).size, 30);
});

test('each pilot city has a non-empty district list with unique slugs', () => {
  for (const city of PILOT_CITIES) {
    assert.ok(city.districts.length > 0, city.name);
    assert.equal(new Set(city.districts.map((district) => district.slug)).size, city.districts.length, city.name);
    assert.ok(city.districts.every((district) => district.slug.length > 0), city.name);
    assert.equal(city.dataStatus, 'NOT_COLLECTED');
  }
});

test('Eskişehir pilot includes Odunpazarı and Tepebaşı', () => {
  const eskisehir = getPilotCity('eskisehir');
  assert.ok(eskisehir);
  assert.ok(eskisehir.districts.some((district) => district.slug === 'odunpazari'));
  assert.ok(eskisehir.districts.some((district) => district.slug === 'tepebasi'));
});
