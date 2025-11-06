import 'package:integration_test/integration_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fundamental/src/pages/restaurant_list_page.dart';
import 'package:fundamental/src/services/api_service.dart';
import 'package:fundamental/src/providers/restaurant_provider.dart';
import 'package:fundamental/src/providers/favorite_provider.dart';
import 'package:fundamental/src/repositories/local_restaurant_repository.dart';
import 'package:fundamental/src/models/restaurant_summary.dart';
import 'package:fundamental/src/models/restaurant_detail.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:fundamental/src/data/database_helper.dart';

class FakeApiService extends ApiService {
  @override
  Future<List<RestaurantSummary>> fetchRestaurantList() async {
    return [
      RestaurantSummary(
        id: 'persist1',
        name: 'Persist Resto',
        city: 'City',
        rating: 4.0,
        pictureId: '',
      ),
    ];
  }

  @override
  Future<RestaurantDetail> fetchRestaurantDetail(String id) async {
    return RestaurantDetail(
      id: id,
      name: 'Persist Resto',
      pictureId: '',
      description: 'Desc',
      city: 'City',
      address: 'Addr',
      rating: 4.0,
      foods: [],
      drinks: [],
      customerReviews: [],
    );
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('favorites persist in SQLite across simulated restart', (
    WidgetTester tester,
  ) async {
    // Ensure clean DB
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'fundamental.db');
    await deleteDatabase(path).catchError((_) {});

    final api = FakeApiService();
    final repo = LocalRestaurantRepository(apiService: api);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => RestaurantProvider(apiService: api),
          ),
          ChangeNotifierProvider<FavoriteProvider>(
            create: (_) => FavoriteProvider(repository: repo),
          ),
        ],
        child: const MaterialApp(home: RestaurantListPage()),
      ),
    );

    // wait for list
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // navigate to detail
    final card = find.byType(Card).first;
    expect(card, findsWidgets);
    await tester.tap(card);
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // toggle favorite
    final favToggle = find.byKey(const Key('detail_favorite_toggle'));
    expect(favToggle, findsOneWidget);
    await tester.tap(favToggle);
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // verify DB contains the favorite by reading via repo
    final favs = await repo.getFavorites();
    expect(favs.where((f) => f.id == 'persist1').isNotEmpty, true);

    // simulate app restart by closing DB and re-creating repository/provider
    await DatabaseHelper.instance.close();

    final repo2 = LocalRestaurantRepository(apiService: api);
    final favoritesAfterRestart = await repo2.getFavorites();
    expect(
      favoritesAfterRestart.where((f) => f.id == 'persist1').isNotEmpty,
      true,
    );
  });
}
