import 'data/favorite_dao.dart';
import '../../src/models/restaurant_model.dart';

class FavoriteRepository {
  final FavoriteDao dao;

  FavoriteRepository({FavoriteDao? dao}) : dao = dao ?? FavoriteDao();

  Future<void> upsert(Restaurant r) async => await dao.upsert(r);
  Future<void> deleteById(String id) async => await dao.deleteById(id);
  Future<bool> exists(String id) async => await dao.exists(id);
  Future<List<Restaurant>> getAll() async => await dao.getAll();
}
