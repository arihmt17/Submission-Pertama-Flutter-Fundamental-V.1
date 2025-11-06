import 'package:flutter_test/flutter_test.dart';
import '../test_helpers.dart';
import 'package:fundamental/src/providers/restaurant_provider.dart';
import 'package:fundamental/src/models/restaurant_summary.dart';
import 'package:fundamental/src/services/api_service.dart';
import 'package:flutter/services.dart';

class FakeApiService extends ApiService {
  Future<List<RestaurantSummary>> fetchRestaurantList() async {
    return [
      RestaurantSummary(
        id: 'r1',
        name: 'Testaurant',
        city: 'Test City',
        rating: 4.5,
        pictureId: '',
      ),
    ];
  }

  Future<List<RestaurantSummary>> searchRestaurants(String query) async {
    final all = await fetchRestaurantList();
    return all.where((r) => r.name.contains(query)).toList();
  }
}

void main() {
  setupTestEnvironment();
  // Mock the connectivity plugin method channel so connectivity checks return a non-none value.
  // Return a String like 'wifi' which the plugin expects and can parse.
  const MethodChannel(
    'dev.fluttercommunity.plus/connectivity',
  ).setMockMethodCallHandler((MethodCall method) async {
    if (method.method == 'check') return 'wifi';
    return null;
  });
  test('should return a list of restaurants', () async {
    final provider = RestaurantProvider(apiService: FakeApiService());
    await provider.fetchRestaurants();
    expect(provider.restaurants.length, greaterThan(0));
  });
}
