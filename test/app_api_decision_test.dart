import 'package:decidoo/src/services/app_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('V7 decision response becomes primary plus alternatives', () {
    final results = parseDecisionResults({
      'decision': {'score': 5.2, 'meal': {'id': 'primary'}},
      'alternatives': [
        {'score': 4.9, 'meal': {'id': 'alternative'}},
      ],
    });

    expect(results, hasLength(2));
    expect((results.first['meal'] as Map)['id'], 'primary');
    expect((results.last['meal'] as Map)['id'], 'alternative');
  });

  test('V7 no-match response becomes an empty list', () {
    expect(
      parseDecisionResults({'decision': null, 'alternatives': const []}),
      isEmpty,
    );
  });
}

  test('OpenStreetMap discovery response parses restaurant candidates', () {
    final restaurants = parseDiscoveryRestaurants({
      'source': 'OpenStreetMap',
      'restaurants': [
        {'sourceId': 'node:123', 'name': 'Test Lokanta'},
        {'sourceId': 'way:456', 'name': 'Test Cafe'},
      ],
    });

    expect(restaurants, hasLength(2));
    expect(restaurants.first['name'], 'Test Lokanta');
  });

  test('OpenStreetMap discovery response without candidates is empty', () {
    expect(parseDiscoveryRestaurants({'restaurants': null}), isEmpty);
  });
