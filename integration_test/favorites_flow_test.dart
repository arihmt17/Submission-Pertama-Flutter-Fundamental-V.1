import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fundamental/src/pages/restaurant_list_page.dart';
import 'package:fundamental/src/pages/restaurant_detail_page.dart';
import 'package:fundamental/src/pages/favorites_page.dart';
import 'package:fundamental/src/services/api_service.dart';
import 'package:fundamental/src/providers/restaurant_provider.dart';
import 'package:fundamental/src/providers/favorite_provider.dart';
import 'package:fundamental/src/providers/settings_provider.dart';
import 'package:fundamental/src/pages/settings_page.dart';
import 'package:fundamental/src/services/settings_service.dart';
import 'package:fundamental/src/services/workmanager_wrapper.dart';
import 'package:workmanager/workmanager.dart' show Constraints;
import 'package:fundamental/src/models/restaurant_summary.dart';
import 'package:fundamental/src/models/restaurant_model.dart';
import 'package:fundamental/src/models/restaurant_detail.dart';
import 'package:fundamental/src/repositories/restaurant_repository.dart';
import 'package:flutter/services.dart';

class FakeApiService extends ApiService {
  @override
  Future<List<RestaurantSummary>> fetchRestaurantList() async {
    return [
      RestaurantSummary(
        id: 'r1',
        name: 'Integration Resto',
        city: 'Test City',
        rating: 4.5,
        pictureId: '',
      ),
    ];
  }

  @override
  Future<RestaurantDetail> fetchRestaurantDetail(String id) async {
    // Provide a basic detail for the restaurant
    return RestaurantDetail(
      id: id,
      name: 'Integration Resto',
      pictureId: '',
      description: 'Desc',
      city: 'City',
      address: 'Address',
      rating: 4.5,
      foods: [],
      drinks: [],
      customerReviews: [],
    );
  }
}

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

class FakeWorkmanagerWrapper implements WorkmanagerWrapper {
  final List<String> registeredPeriodic = [];
  final List<String> registeredOneOff = [];
  final List<String> canceled = [];

  @override
  Future<void> cancelByUniqueName(String uniqueName) async {
    canceled.add(uniqueName);
  }

  @override
  Future<void> registerOneOffTask(
    String uniqueName,
    String taskName, {
    Duration? initialDelay,
  }) async {
    registeredOneOff.add(uniqueName);
  }

  @override
  Future<void> registerPeriodicTask(
    String uniqueName,
    String taskName, {
    Duration? frequency,
    Duration? initialDelay,
    Constraints? constraints,
  }) async {
    registeredPeriodic.add(uniqueName);
  }
}

class FakeSettingsService implements SettingsService {
  bool _dark = false;
  bool _daily = false;

  @override
  Future<bool> isDarkTheme() async => _dark;

  @override
  Future<void> setDarkTheme(bool value) async {
    _dark = value;
  }

  @override
  Future<bool> isDailyReminderActive() async => _daily;

  @override
  Future<void> setDailyReminderActive(bool value) async {
    _daily = value;
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Mock connectivity plugin channel used by providers
  const MethodChannel(
    'dev.fluttercommunity.plus/connectivity',
  ).setMockMethodCallHandler((MethodCall method) async {
    if (method.method == 'check') return 'wifi';
    return null;
  });

  testWidgets('full favorites flow: list -> detail -> toggle -> favorites', (
    WidgetTester tester,
  ) async {
    final api = FakeApiService();
    final repo = InMemoryRepo();
    final fakeWork = FakeWorkmanagerWrapper();
    final fakeSettingsService = FakeSettingsService();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => RestaurantProvider(apiService: api),
          ),
          ChangeNotifierProvider<FavoriteProvider>(
            create: (_) => FavoriteProvider(repository: repo),
          ),
          ChangeNotifierProvider<SettingsProvider>(
            create: (_) => SettingsProvider(
              service: fakeSettingsService,
              workmanager: fakeWork,
            ),
          ),
        ],
        child: MaterialApp(
          home: const RestaurantListPage(),
          onGenerateRoute: (settings) {
            if (settings.name == '/detail' && settings.arguments is Map) {
              final args = settings.arguments as Map;
              final id = args['id'] as String?;
              if (id != null) {
                return MaterialPageRoute(
                  builder: (_) => RestaurantDetailPage(id: id, apiService: api),
                );
              }
            }
            if (settings.name == FavoritesPage.routeName) {
              return MaterialPageRoute(builder: (_) => const FavoritesPage());
            }
            if (settings.name == SettingsPage.routeName) {
              return MaterialPageRoute(builder: (_) => const SettingsPage());
            }
            return null;
          },
        ),
      ),
    );

    // Wait for the list to load
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Tap the first restaurant card
    final card = find.byType(Card).first;
    expect(card, findsWidgets);
    await tester.tap(card);
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Toggle favorite
    final favToggle = find.byKey(const Key('detail_favorite_toggle'));
    expect(favToggle, findsOneWidget);
    await tester.tap(favToggle);
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // Go back to list
    await tester.pageBack();
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // Open favorites via app bar icon
    final favIcon = find.byTooltip('Favorites');
    expect(favIcon, findsOneWidget);
    await tester.tap(favIcon);
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // Verify favorites page contains our restaurant
    expect(find.text('Integration Resto'), findsOneWidget);

    // Now verify Workmanager registration by toggling the daily reminder in settings
    // Open settings via app bar action
    final settingsIcon = find.byTooltip('Settings');
    expect(settingsIcon, findsOneWidget);
    await tester.tap(settingsIcon);
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // Find the Daily Reminder switch and toggle it on
    final reminderSwitch = find.widgetWithText(
      SwitchListTile,
      'Daily Reminder (11:00 AM)',
    );
    expect(reminderSwitch, findsOneWidget);
    await tester.tap(reminderSwitch);
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // The fake workmanager should have recorded periodic registrations
    expect(fakeWork.registeredPeriodic.isNotEmpty, true);
    // Ensure the favorites sync task unique name was used
    expect(
      fakeWork.registeredPeriodic.any(
        (n) => n.contains('favorites_sync_task_unique'),
      ),
      true,
    );
  });
}
