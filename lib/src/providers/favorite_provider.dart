import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_client.dart';
import '../models/restaurant_model.dart';
import '../repositories/restaurant_repository.dart';

class FavoriteProvider with ChangeNotifier {
  final RestaurantRepository repository;

  final NotificationClient? notificationService;

  FavoriteProvider({
    required this.repository,
    NotificationClient? notificationService,
  }) : notificationService =
           notificationService ?? const RealNotificationClient() {
    _loadFavorites();
  }

  List<Restaurant> _favorites = [];
  final Set<String> _favoriteIds = {};
  String _error = '';

  List<Restaurant> get favorites => List.unmodifiable(_favorites);
  String get error => _error;
  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);

  Future<void> _loadFavorites() async {
    try {
      // Load favorites from DB first (source of truth).
      final list = await repository.getFavorites();
      _favorites = list;
      _favoriteIds.clear();
      for (final r in _favorites) {
        _favoriteIds.add(r.id);
      }
      _error = '';
    } catch (e) {
      _favorites = [];
      _error = 'Failed to load favorites';
    }
    notifyListeners();
  }

  Future<bool> addFavorite(Restaurant restaurant) async {
    try {
      final ok = await repository.addFavorite(restaurant);
      if (ok) {
        final exists = _favoriteIds.contains(restaurant.id);
        if (!exists) {
          _favorites.add(restaurant);
          _favoriteIds.add(restaurant.id);
          notifyListeners();
          // Persist id to SharedPreferences for quick restore (non-fatal)
          try {
            final prefs = await SharedPreferences.getInstance();
            final ids = prefs.getStringList('favorite_ids') ?? [];
            if (!ids.contains(restaurant.id)) {
              ids.add(restaurant.id);
              await prefs.setStringList('favorite_ids', ids);
            }
          } catch (_) {
            // ignore SharedPreferences errors in tests/environments without the plugin
          }
          // Show a simple immediate notification to confirm action.
          try {
            await notificationService?.showDailyReminder(
              id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
              title: 'Added to favorites',
              body: '${restaurant.name} was added to your favorites',
            );
          } catch (_) {}
        }
      }
      return ok;
    } catch (e) {
      _error = 'Failed to add favorite';
      notifyListeners();
      return false;
    }
  }

  Future<bool> removeFavorite(String id) async {
    try {
      final ok = await repository.removeFavorite(id);
      if (ok) {
        _favorites.removeWhere((r) => r.id == id);
        _favoriteIds.remove(id);
        notifyListeners();
        try {
          final prefs = await SharedPreferences.getInstance();
          final ids = prefs.getStringList('favorite_ids') ?? [];
          if (ids.contains(id)) {
            ids.remove(id);
            await prefs.setStringList('favorite_ids', ids);
          }
        } catch (_) {
          // ignore prefs errors
        }
        try {
          await notificationService?.showDailyReminder(
            id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
            title: 'Removed from favorites',
            body: 'Restaurant removed from favorites',
          );
        } catch (_) {}
      }
      return ok;
    } catch (e) {
      _error = 'Failed to remove favorite';
      notifyListeners();
      return false;
    }
  }

  /// Toggle favorite status for a restaurant. Accepts either a full
  /// [Restaurant] or a lightweight summary.
  Future<void> toggleFavorite(Restaurant restaurant) async {
    if (_favoriteIds.contains(restaurant.id)) {
      await removeFavorite(restaurant.id);
    } else {
      await addFavorite(restaurant);
    }
  }

  Future<bool> isFavorite(String id) async {
    try {
      return await repository.isFavorite(id);
    } catch (e) {
      return false;
    }
  }

  /// Synchronous check for favorite status using the in-memory cache.
  /// Returns false while the favorites are still loading.
  bool isFavoriteSync(String id) {
    return _favoriteIds.contains(id);
  }
}
