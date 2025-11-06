import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../test_helpers.dart';
import 'package:provider/provider.dart';
import 'package:fundamental/src/pages/restaurant_detail_page.dart';
import 'package:fundamental/src/services/api_service.dart';
import 'package:fundamental/src/models/restaurant_detail.dart';
import 'package:fundamental/src/models/restaurant_model.dart';
import 'package:fundamental/src/providers/favorite_provider.dart';
import 'package:fundamental/src/repositories/restaurant_repository.dart';

class FakeApiService extends ApiService {
  @override
  Future<RestaurantDetail> fetchRestaurantDetail(String id) async {
    return RestaurantDetail(
      id: id,
      name: 'Fake Resto',
      pictureId: '',
      description: 'Desc',
      city: 'City',
      address: 'Address',
      rating: 4.2,
      foods: [],
      drinks: [],
      customerReviews: [],
    );
  }
}

class InMemoryRepo implements RestaurantRepository {
  final Map<String, dynamic> _store = {};

  @override
  Future<bool> addFavorite(Restaurant restaurant) async {
    _store[restaurant.id] = restaurant;
    return true;
  }

  @override
  Future<List<Restaurant>> getFavorites() async {
    return _store.values.cast<Restaurant>().toList();
  }

  @override
  Future<bool> isFavorite(String id) async {
    return _store.containsKey(id);
  }

  @override
  Future<bool> removeFavorite(String id) async {
    return _store.remove(id) != null;
  }

  @override
  Future<List<Restaurant>> getRestaurants() async => [];

  @override
  Future<bool> syncFavorites(List<Restaurant> favorites) async => true;
}

void main() {
  // Initialize test bindings and mock common platform channels
  setupTestEnvironment();

  testWidgets('favorite button toggles favorite state', (
    WidgetTester tester,
  ) async {
    final repo = InMemoryRepo();
    final favProvider = FavoriteProvider(repository: repo);

    await tester.pumpWidget(
      ChangeNotifierProvider<FavoriteProvider>.value(
        value: favProvider,
        child: MaterialApp(
          home: RestaurantDetailPage(id: 'r1', apiService: FakeApiService()),
        ),
      ),
    );

    // wait for async fetchDetail and provider updates
    await tester.pumpAndSettle();

    // Initially the favorite toggle button should exist
    expect(find.byKey(const Key('detail_favorite_toggle')), findsOneWidget);

    // Tap the favorite toggle
    await tester.tap(find.byKey(const Key('detail_favorite_toggle')));
    await tester.pumpAndSettle();

    // Now should show filled favorite icon
    expect(find.byIcon(Icons.favorite), findsOneWidget);

    // Tap again to remove
    await tester.tap(find.byKey(const Key('detail_favorite_toggle')));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
  });
}
