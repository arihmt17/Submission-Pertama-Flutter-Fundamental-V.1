import 'package:fundamental/src/services/notification_client.dart';

class FakeNotificationClient implements NotificationClient {
  int? lastId;
  String? lastTitle;
  String? lastBody;
  String? lastPayload;
  String? lastSound;

  bool testNotificationShown = false;

  @override
  Future<void> showDailyReminder({
    required int id,
    required String title,
    required String body,
    String? payload,
    String? sound,
  }) async {
    lastId = id;
    lastTitle = title;
    lastBody = body;
    lastPayload = payload;
    lastSound = sound;
  }

  @override
  Future<void> showTestNotification() async {
    testNotificationShown = true;
  }
}
