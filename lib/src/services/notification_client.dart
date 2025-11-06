import 'notification_service.dart';

/// A small instance-based wrapper around the static `NotificationService` so
/// callers can inject a test double or an instance that implements the
/// notification contract. This improves testability of providers that trigger
/// notification side-effects.
abstract class NotificationClient {
  Future<void> showDailyReminder({
    required int id,
    required String title,
    required String body,
    String? payload,
    String? sound,
  });

  Future<void> showTestNotification();
}

class RealNotificationClient implements NotificationClient {
  const RealNotificationClient();

  @override
  Future<void> showDailyReminder({
    required int id,
    required String title,
    required String body,
    String? payload,
    String? sound,
  }) async {
    await NotificationService.showDailyReminder(
      id: id,
      title: title,
      body: body,
      payload: payload,
      sound: sound,
    );
  }

  @override
  Future<void> showTestNotification() async {
    await NotificationService.showTestNotification();
  }
}
