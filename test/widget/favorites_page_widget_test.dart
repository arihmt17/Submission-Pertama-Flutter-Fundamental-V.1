import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../test_helpers.dart';
import 'package:provider/provider.dart';
import 'package:fundamental/src/pages/favorites_page.dart';
import 'package:fundamental/src/providers/favorite_provider.dart';
import 'package:fundamental/src/models/restaurant_model.dart';
import 'package:fundamental/src/repositories/restaurant_repository.dart';
import 'package:flutter/services.dart';

class InMemoryRepo implements RestaurantRepository {
  final Map<String, Restaurant> _store = {};

  @override
  Future<bool> addFavorite(Restaurant restaurant) async {
    _store[restaurant.id] = restaurant;
    return true;
  }

  @override
  Future<List<Restaurant>> getFavorites() async {
    return _store.values.toList();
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

// Test-specific provider subclass to avoid side-effects (notifications/shared_prefs)
class TestFavoriteProvider extends FavoriteProvider {
  final List<Restaurant> _myFavorites = [];

  TestFavoriteProvider(RestaurantRepository repository)
    : super(repository: repository);

  @override
  List<Restaurant> get favorites => List.unmodifiable(_myFavorites);

  @override
  Future<bool> addFavorite(Restaurant restaurant) async {
    _myFavorites.add(restaurant);
    notifyListeners();
    return true;
  }

  @override
  Future<bool> removeFavorite(String id) async {
    _myFavorites.removeWhere((r) => r.id == id);
    notifyListeners();
    return true;
  }

  @override
  Future<bool> isFavorite(String id) async {
    return _myFavorites.any((r) => r.id == id);
  }
}

void main() {
  setupTestEnvironment();
  // Mock connectivity plugin
  const MethodChannel(
    'dev.fluttercommunity.plus/connectivity',
  ).setMockMethodCallHandler((MethodCall method) async {
    if (method.method == 'check') return 'wifi';
    return null;
  });

  testWidgets('favorites page updates when provider changes', (
    WidgetTester tester,
  ) async {
    final repo = InMemoryRepo();
    final provider = TestFavoriteProvider(repo);

    await tester.pumpWidget(
      ChangeNotifierProvider<FavoriteProvider>.value(
        value: provider,
        child: const MaterialApp(home: FavoritesPage()),
      ),
    );

    // Allow initial async work to complete (favorites loading)
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Initially empty
    expect(find.text('No favorites yet'), findsOneWidget);

    // Add a favorite directly via provider
    final r = Restaurant(
      id: 'f1',
      name: 'FavTest',
      pictureId: '',
      city: 'C',
      rating: 4.1,
    );
    await provider.addFavorite(r);

    // Rebuild and allow provider to notify listeners
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Now the favorites list should show the restaurant
    expect(find.text('FavTest'), findsOneWidget);
  });
}
