import '../../../src/data/database_helper.dart';
import '../../../src/models/restaurant_model.dart';

/// Simple DAO wrapper around the existing DatabaseHelper to provide a
/// focused interface for favorites under the features/ namespace.
class FavoriteDao {
  final DatabaseHelper _db = DatabaseHelper.instance;

  Future<void> upsert(Restaurant r) async {
    await _db.insertFavorite(r);
  }

  Future<void> deleteById(String id) async {
    await _db.removeFavorite(id);
  }

  Future<bool> exists(String id) async {
    return await _db.isFavorite(id);
  }

  Future<List<Restaurant>> getAll() async {
    return await _db.getFavorites();
  }
}
