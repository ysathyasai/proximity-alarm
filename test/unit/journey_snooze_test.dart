import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:proximity_alarm/core/constants/app_constants.dart';
import 'package:proximity_alarm/data/models/destination.dart';
import 'package:proximity_alarm/data/models/journey.dart';
import 'package:proximity_alarm/data/repositories/local_storage_repository.dart';
import 'package:proximity_alarm/providers/journey_provider.dart';
import 'package:proximity_alarm/services/alarm_service.dart';
import 'package:proximity_alarm/services/background_monitoring_service.dart';
import 'package:proximity_alarm/services/location_service.dart';
import 'package:proximity_alarm/services/notification_service.dart';
import 'package:proximity_alarm/services/routing_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Location extends Fake implements LocationService {
  @override
  Stream<ServiceStatus> get serviceStatusStream => const Stream.empty();

  @override
  Future<LocationReading?> getCurrentLocation() async => LocationReading(
    position: const LatLng(0, 0.0001),
    accuracy: 5,
    speedMetersPerSec: 5,
    heading: 0,
    timestamp: DateTime(2020),
    isAccurate: true,
  );

  @override
  void updateDistanceFilter(int meters) {}

  @override
  void stopTracking() {}
}

class _Alarm extends Fake implements AlarmService {
  int starts = 0;
  int stops = 0;
  Completer<void>? delayedStop;
  Completer<void>? nextStartup;
  final autoDismiss = <VoidCallback>[];

  @override
  Future<void> startAlarm({
    required String soundId,
    String? customSoundPath,
    required bool vibrationEnabled,
    VibrationPatternType vibrationPattern = VibrationPatternType.continuous,
    bool volumeEscalation = true,
    int volumeRampSeconds = 10,
    double targetVolume = 1.0,
    int maxDurationMinutes = 5,
    VoidCallback? onAutoDismiss,
  }) async {
    starts++;
    if (onAutoDismiss != null) autoDismiss.add(onAutoDismiss);
    final pending = nextStartup;
    nextStartup = null;
    await pending?.future;
  }

  @override
  Future<void> stopAlarm() async {
    stops++;
    await delayedStop?.future;
  }
}

class _Notifications extends Fake implements NotificationService {
  int shown = 0;

  @override
  Stream<String?> get actionStream => const Stream.empty();

  @override
  Future<void> showAlarmNotification() async {
    shown++;
  }

  @override
  Future<void> cancelAlarmNotification() async {}
}

class _Background extends Fake implements BackgroundMonitoringService {
  @override
  void addDataCallback(Function(Object) callback) {}

  @override
  Future<void> updateNotification({
    required String destinationName,
    required String distanceRemaining,
    required String etaText,
    required String monitoringStatus,
  }) async {}

  @override
  Future<void> stopForegroundMonitoring() async {}
}

void main() {
  late JourneyProvider provider;
  late LocalStorageRepository repository;
  late _Alarm alarm;
  late _Notifications notifications;

  Future<VoidCallback> ring(
    WidgetTester tester, {
    Completer<void>? firstAudio,
  }) async {
    SharedPreferences.setMockInitialValues({});
    repository = LocalStorageRepository(await SharedPreferences.getInstance());
    alarm = _Alarm()..nextStartup = firstAudio;
    notifications = _Notifications();
    provider = JourneyProvider(
      locationService: _Location(),
      routingService: _Routing(),
      alarmService: alarm,
      notificationService: notifications,
      backgroundService: _Background(),
      repository: repository,
    );
    var disposed = false;
    void dispose() {
      if (!disposed) provider.dispose();
      disposed = true;
    }

    addTearDown(dispose);
    await tester.pump();
    provider.testAlarmImmediately(
      testDestination: Destination(
        name: 'Synthetic stop',
        address: 'Test fixture',
        latitude: 0,
        longitude: 0,
      ),
    );
    await tester.pump();
    expect(alarm.starts, 1);
    expect(notifications.shown, firstAudio == null ? 1 : 0);
    return dispose;
  }

  testWidgets('in-range readings and preview cannot break snooze', (
    tester,
  ) async {
    await ring(tester);
    await provider.snoozeAlarm(2);
    provider.simulateApproachStep();
    provider.testAlarmImmediately();
    await tester.pump(
      const Duration(minutes: 2) - const Duration(milliseconds: 1),
    );
    expect(provider.status, JourneyStatus.approaching);
    expect(alarm.starts, 1);
    expect(notifications.shown, 1);

    await tester.pump(const Duration(milliseconds: 1));
    expect(provider.isAlarmActive, isTrue);
    expect(alarm.starts, 2);
    expect(notifications.shown, 2);

    provider.simulateApproachStep();
    await tester.pump(const Duration(minutes: 3));
    expect(alarm.starts, 2);
    expect(notifications.shown, 2);
  });

  testWidgets('stop cancels snooze and records that the alarm already rang', (
    tester,
  ) async {
    await ring(tester);
    await provider.snoozeAlarm(1);
    await provider.stopJourney();
    await tester.pump(const Duration(minutes: 2));
    expect(provider.isJourneyActive, isFalse);
    expect(alarm.starts, 1);
    final history = await repository.loadJourneyHistory();
    expect(history.single.alarmTriggered, isTrue);
    expect(history.single.alarmTriggeredAt, isNotNull);
  });

  testWidgets('reset during platform shutdown cannot reschedule the alarm', (
    tester,
  ) async {
    await ring(tester);
    alarm.delayedStop = Completer<void>();
    final snooze = provider.snoozeAlarm(1);
    provider.resetToIdle();
    alarm.delayedStop!.complete();
    await snooze;
    await tester.pump(const Duration(minutes: 2));
    expect(provider.status, JourneyStatus.idle);
    expect(alarm.starts, 1);
    expect(notifications.shown, 1);
  });

  testWidgets('default duration ignores duplicate snooze taps', (tester) async {
    await ring(tester);
    final original = provider.snoozeAlarm();
    await provider.snoozeAlarm(1);
    await original;
    await tester.pump(const Duration(minutes: 2));
    expect(alarm.starts, 1);
    await tester.pump(const Duration(minutes: 1));
    expect(alarm.starts, 2);
  });

  testWidgets('disposing a snoozed alarm cancels its timer', (tester) async {
    final dispose = await ring(tester);
    await provider.snoozeAlarm(1);
    dispose();
    await tester.pump(const Duration(minutes: 2));
    expect(alarm.starts, 1);
  });

  testWidgets('concurrent stop and dismiss complete one journey once', (
    tester,
  ) async {
    await ring(tester);
    alarm.delayedStop = Completer<void>();
    final dismiss = provider.dismissAlarm();
    final stop = provider.stopJourney(outcome: JourneyOutcome.cancelledByUser);
    await tester.pump();
    alarm.delayedStop!.complete();
    await Future.wait([dismiss, stop]);

    final history = await repository.loadJourneyHistory();
    expect(alarm.stops, 1);
    expect(provider.status, JourneyStatus.dismissed);
    expect(history.single.outcome, JourneyOutcome.alarmTriggeredAndDismissed);
    expect(history.single.alarmTriggered, isTrue);
  });

  testWidgets('stale stop is ignored but a later alarm can finish normally', (
    tester,
  ) async {
    await ring(tester);
    await provider.stopJourney(outcome: JourneyOutcome.cancelledByUser);
    await provider.dismissAlarm();
    await provider.stopJourney();

    final first = await repository.loadJourneyHistory();
    expect(first.single.outcome, JourneyOutcome.cancelledByUser);
    expect(alarm.stops, 1);

    provider.resetToIdle();
    provider.testAlarmImmediately();
    await tester.pump();
    await provider.dismissAlarm();
    final history = await repository.loadJourneyHistory();
    expect(alarm.starts, 2);
    expect(history.map((j) => j.outcome), [
      JourneyOutcome.alarmTriggeredAndDismissed,
      JourneyOutcome.cancelledByUser,
    ]);
  });

  testWidgets(
    'a stopped journey cannot publish its waiting alarm notification',
    (tester) async {
      final firstAudio = Completer<void>();
      await ring(tester, firstAudio: firstAudio);
      await provider.stopJourney(outcome: JourneyOutcome.cancelledByUser);
      firstAudio.complete();
      await tester.pump();
      expect(notifications.shown, 0);
      expect(provider.isJourneyActive, isFalse);
    },
  );

  testWidgets('old startup and timer cannot interfere with a newer alarm', (
    tester,
  ) async {
    final firstAudio = Completer<void>();
    await ring(tester, firstAudio: firstAudio);
    await provider.dismissAlarm();
    provider.resetToIdle();
    provider.testAlarmImmediately();
    await tester.pump();
    expect(notifications.shown, 1);

    firstAudio.complete();
    await tester.pump();
    alarm.autoDismiss.first();
    await tester.pump();
    expect(notifications.shown, 1);
    expect(provider.isAlarmActive, isTrue);
    expect(alarm.stops, 1);
    await provider.dismissAlarm();
  });

  testWidgets('dismissing a snoozed alarm cancels its timer', (tester) async {
    await ring(tester);
    await provider.snoozeAlarm(1);
    await provider.dismissAlarm();
    await tester.pump(const Duration(minutes: 2));
    expect(provider.status, JourneyStatus.dismissed);
    expect(alarm.starts, 1);
  });
}

class _Routing extends Fake implements RoutingService {}
