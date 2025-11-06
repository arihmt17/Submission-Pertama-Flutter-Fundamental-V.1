import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../test_helpers.dart';
import 'package:provider/provider.dart';
import 'package:fundamental/src/pages/restaurant_list_page.dart';
import 'package:fundamental/src/services/api_service.dart';
import 'package:fundamental/src/providers/restaurant_provider.dart';
import 'package:fundamental/src/models/restaurant_summary.dart';
import 'package:flutter/services.dart';

class SlowApiService extends ApiService {
  @override
  Future<List<RestaurantSummary>> fetchRestaurantList() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return [
      RestaurantSummary(
        id: 'r1',
        name: 'Slow Resto',
        city: 'City',
        rating: 4.0,
        pictureId: '',
      ),
    ];
  }
}

void main() {
  setupTestEnvironment();
  // Mock connectivity to avoid plugin errors
  const MethodChannel(
    'dev.fluttercommunity.plus/connectivity',
  ).setMockMethodCallHandler((MethodCall method) async {
    if (method.method == 'check') return 'wifi';
    return null;
  });

  testWidgets('shows loading skeleton while fetching restaurants', (
    WidgetTester tester,
  ) async {
    final api = SlowApiService();
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => RestaurantProvider(apiService: api),
        child: const MaterialApp(home: RestaurantListPage()),
      ),
    );

    // Immediately after pump, provider should be in Loading state and skeletons shown
    await tester.pump();

    // The skeleton uses a ListView with Cards; verify we find at least one Card while loading
    final cardFinder = find.byType(Card);
    expect(cardFinder, findsWidgets);

    // Let the fetch complete
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // After fetch, real list items should be present
    expect(find.text('Slow Resto'), findsOneWidget);
  });
}
