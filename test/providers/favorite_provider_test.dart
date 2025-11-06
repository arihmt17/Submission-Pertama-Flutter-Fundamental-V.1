import 'package:flutter_test/flutter_test.dart';
import '../test_helpers.dart';
import 'package:fundamental/src/providers/favorite_provider.dart';
import 'package:fundamental/src/models/restaurant_model.dart';
import 'package:fundamental/src/repositories/restaurant_repository.dart';
import '../fakes/fake_notification_client.dart';

class _FakeRepository implements RestaurantRepository {
  final Map<String, Restaurant> _store = {};

  @override
  Future<bool> addFavorite(Restaurant restaurant) async {
    if (_store.containsKey(restaurant.id)) return true; // idempotent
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
  Future<bool> syncFavorites(List<Restaurant> favorites) async {
    // no-op in tests
    return true;
  }

  // Unused network methods (not implemented for test)
  @override
  Future<List<Restaurant>> getRestaurants() => throw UnimplementedError();
}

class _FailingRepository extends _FakeRepository {
  @override
  Future<bool> addFavorite(Restaurant restaurant) async =>
      throw Exception('DB error');
}

void main() {
  setupTestEnvironment();

  group('FavoriteProvider', () {
    test('adds favorite and prevents duplicates', () async {
      final repo = _FakeRepository();
      final fakeNotif = FakeNotificationClient();
      final provider = FavoriteProvider(
        repository: repo,
        notificationService: fakeNotif,
      );
      final r = Restaurant(
        id: '1',
        name: 'A',
        pictureId: 'p1',
        city: 'X',
        rating: 4.0,
      );
      final ok1 = await provider.addFavorite(r);
      expect(ok1, isTrue);
      // Notification should have been requested for the add action
      expect(fakeNotif.lastTitle, contains('Added'));
      expect(fakeNotif.lastBody, contains(r.name));
      final ok2 = await provider.addFavorite(r);
      expect(ok2, isTrue);
      // favorites should contain only one item
      expect(provider.favorites.length, 1);
    });

    test('removes favorite and triggers notification', () async {
      final repo = _FakeRepository();
      final fakeNotif = FakeNotificationClient();
      final provider = FavoriteProvider(
        repository: repo,
        notificationService: fakeNotif,
      );
      final r = Restaurant(
        id: '3',
        name: 'C',
        pictureId: 'p3',
        city: 'Z',
        rating: 4.5,
      );
      // add first
      final added = await provider.addFavorite(r);
      expect(added, isTrue);
      // then remove
      final removed = await provider.removeFavorite(r.id);
      expect(removed, isTrue);
      // Notification should have been requested for the remove action
      expect(fakeNotif.lastTitle, contains('Removed'));
      expect(fakeNotif.lastBody, contains('Restaurant removed'));
      expect(provider.favorites.any((fr) => fr.id == r.id), isFalse);
    });

    test('handles DB failure gracefully', () async {
      final repo = _FailingRepository();
      final fakeNotif = FakeNotificationClient();
      final provider = FavoriteProvider(
        repository: repo,
        notificationService: fakeNotif,
      );
      final r = Restaurant(
        id: '2',
        name: 'B',
        pictureId: 'p2',
        city: 'Y',
        rating: 3.5,
      );
      final ok = await provider.addFavorite(r);
      expect(ok, isFalse);
      expect(provider.error, contains('Failed to add'));
    });
  });
}
