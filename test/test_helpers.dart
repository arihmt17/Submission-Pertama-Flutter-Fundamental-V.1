import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Call this at the start of tests to ensure test bindings are initialized
/// and to provide simple MethodChannel mocks for common plugins used in
/// widget/unit tests (connectivity, local_notifications).
void setupTestEnvironment() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // connectivity_plus uses the channel 'dev.fluttercommunity.plus/connectivity'
  const connectivityChannel = MethodChannel(
    'dev.fluttercommunity.plus/connectivity',
  );
  connectivityChannel.setMockMethodCallHandler((call) async {
    // Common methods used by connectivity_plus: 'check' / 'checkConnectivity'
    if (call.method == 'check' || call.method == 'checkConnectivity') {
      // Return a platform-expected string value like 'wifi' so the plugin
      // can parse it consistently in tests.
      return 'wifi';
    }
    return null;
  });

  // Older channel name to be safe
  const altConnectivity = MethodChannel('plugins.flutter.io/connectivity');
  altConnectivity.setMockMethodCallHandler((call) async {
    if (call.method == 'check' || call.method == 'checkConnectivity')
      return 'wifi';
    return null;
  });

  // flutter_local_notifications uses 'dexterous.com/flutter/local_notifications'
  const localNotif = MethodChannel('dexterous.com/flutter/local_notifications');
  localNotif.setMockMethodCallHandler((call) async {
    // Return defaults/null for calls; tests typically don't rely on responses
    return null;
  });
}
