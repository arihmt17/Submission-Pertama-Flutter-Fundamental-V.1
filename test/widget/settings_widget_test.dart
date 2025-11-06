import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../test_helpers.dart';
import 'package:provider/provider.dart';
import 'package:fundamental/src/pages/settings_page.dart';
import 'package:fundamental/src/providers/settings_provider.dart';
import 'package:fundamental/src/services/settings_service.dart';
import 'package:fundamental/src/services/workmanager_wrapper.dart';
import 'package:workmanager/workmanager.dart' show Constraints;
import 'package:flutter/services.dart';

class FakeSettingsService extends SettingsService {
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

class FakeWorkmanagerWrapper implements WorkmanagerWrapper {
  final List<String> registeredPeriodic = [];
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
    // no-op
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

void main() {
  setupTestEnvironment();

  // Mock connectivity to be safe
  const MethodChannel(
    'dev.fluttercommunity.plus/connectivity',
  ).setMockMethodCallHandler((MethodCall method) async {
    if (method.method == 'check') return 'wifi';
    return null;
  });

  testWidgets('theme toggle updates provider and persists via service', (
    WidgetTester tester,
  ) async {
    final service = FakeSettingsService();
    final work = FakeWorkmanagerWrapper();
    final provider = SettingsProvider(service: service, workmanager: work);

    await tester.pumpWidget(
      ChangeNotifierProvider<SettingsProvider>.value(
        value: provider,
        child: const MaterialApp(home: SettingsPage()),
      ),
    );

    // Wait for provider to load
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // Find the Dark Theme SwitchListTile
    final switchTile = find.widgetWithText(SwitchListTile, 'Dark Theme');
    expect(switchTile, findsOneWidget);

    // Toggle it on
    await tester.tap(switchTile);
    await tester.pumpAndSettle();

    // SnackBar should appear with 'Theme set to Dark'
    expect(find.text('Theme set to Dark'), findsOneWidget);
    expect(provider.isDark, isTrue);
    expect(await service.isDarkTheme(), isTrue);

    // Toggle it off and verify provider and service updated (snackbar may not be visible)
    await tester.tap(switchTile);
    await tester.pumpAndSettle();
    expect(provider.isDark, isFalse);
    expect(await service.isDarkTheme(), isFalse);
  });
}
