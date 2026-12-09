import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart'
    as background;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:proximity_alarm/services/background_monitoring_service.dart';
import 'package:proximity_alarm/services/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const local = MethodChannel('dexterous.com/flutter/local_notifications');
  const foreground = MethodChannel('flutter_foreground_task/methods');

  test(
    'urgent alert carries no destination details and keeps alarm actions',
    () async {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      Map<Object?, Object?>? message;
      messenger.setMockMethodCallHandler(local, (call) async {
        expect(call.method, 'show');
        message = call.arguments as Map<Object?, Object?>;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(local, null));

      await NotificationService().showAlarmNotification();

      final alert = message!;
      expect(alert['body'], isNot(contains('Synthetic private stop')));
      expect(alert['body'], isNot(contains('1.23 km')));
      expect(alert['payload'], 'ALARM_ACTIVE');
      final android = alert['platformSpecifics'] as Map<Object?, Object?>;
      expect(android['fullScreenIntent'], isTrue);
      expect(android['ongoing'], isTrue);
      expect(android['actions'].toString(), contains('DISMISS_ALARM'));
      // Android local notifications serialize the Flutter enum index.
      expect(android['visibility'], 0);
    },
  );

  test(
    'foreground tracking asks Android to conceal notification details',
    () async {
      var running = false;
      messenger.setMockMethodCallHandler(foreground, (call) async {
        switch (call.method) {
          case 'isRunningService':
            return running;
          case 'startService':
            running = true;
            return null;
          case 'sendData':
            return null;
          case 'stopService':
            running = false;
            return null;
          default:
            throw MissingPluginException(call.method);
        }
      });
      addTearDown(() => messenger.setMockMethodCallHandler(foreground, null));

      final service = BackgroundMonitoringService();
      expect(
        await service.startForegroundMonitoring(
          destinationName: 'Synthetic private stop',
          destinationLat: 0,
          destinationLng: 0,
          radiusMeters: 500,
          prepWindowMinutes: 5,
          initialStatusText: 'Synthetic status',
        ),
        isTrue,
      );
      try {
        // The foreground plugin serializes native VISIBILITY_PRIVATE as zero.
        expect(
          background.FlutterForegroundTask.androidNotificationOptions!
              .toJson()['visibility'],
          0,
        );
      } finally {
        await service.stopForegroundMonitoring();
      }
    },
  );
}
