import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:proximity_alarm/data/models/destination.dart';
import 'package:proximity_alarm/data/models/journey.dart';
import 'package:proximity_alarm/data/repositories/local_storage_repository.dart';
import 'package:proximity_alarm/presentation/screens/active_journey_screen.dart';
import 'package:proximity_alarm/providers/journey_provider.dart';
import 'package:proximity_alarm/providers/settings_provider.dart';
import 'package:proximity_alarm/services/alarm_service.dart';
import 'package:proximity_alarm/services/background_monitoring_service.dart';
import 'package:proximity_alarm/services/location_service.dart';
import 'package:proximity_alarm/services/notification_service.dart';
import 'package:proximity_alarm/services/routing_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Location extends Fake implements LocationService {
  int trackingStarts = 0;
  int subscriptions = 0;
  final samples = StreamController<LocationReading>.broadcast();
  final serviceStatus = StreamController<ServiceStatus>.broadcast();

  @override
  Stream<ServiceStatus> get serviceStatusStream => serviceStatus.stream;

  @override
  Future<LocationReading?> getCurrentLocation() async => null;

  @override
  Stream<LocationReading> get locationStream {
    subscriptions++;
    return samples.stream;
  }

  @override
  void startTracking({int distanceFilterMeters = 15}) => trackingStarts++;

  @override
  void stopTracking() {}

  @override
  void updateDistanceFilter(int meters) {}
}

class _Background extends Fake implements BackgroundMonitoringService {
  int starts = 0;
  int updates = 0;
  String? latestMonitoringStatus;
  String? latestEta;
  final replies = <Completer<bool>>[];

  @override
  void addDataCallback(Function(Object) callback) {}

  @override
  Future<bool> startForegroundMonitoring({
    required String destinationName,
    required double destinationLat,
    required double destinationLng,
    required double radiusMeters,
    required int prepWindowMinutes,
    required String initialStatusText,
  }) {
    starts++;
    final result = Completer<bool>();
    replies.add(result);
    return result.future;
  }

  @override
  Future<void> updateNotification({
    required String destinationName,
    required String distanceRemaining,
    required String etaText,
    required String monitoringStatus,
  }) async {
    updates++;
    latestMonitoringStatus = monitoringStatus;
    latestEta = etaText;
  }

  @override
  Future<void> stopForegroundMonitoring() async {}
}

class _Alarm extends Fake implements AlarmService {
  @override
  Future<void> stopAlarm() async {}
}

class _Notifications extends Fake implements NotificationService {
  @override
  Stream<String?> get actionStream => const Stream.empty();

  @override
  Future<void> cancelAlarmNotification() async {}
}

class _Routing extends Fake implements RoutingService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const geoChannel = MethodChannel('flutter.baseflow.com/geolocator');
  const foregroundChannel = MethodChannel('flutter_foreground_task/methods');
  late JourneyProvider provider;
  late LocalStorageRepository repository;
  late _Location location;
  late _Background background;

  Future<void> setup(WidgetTester tester, {Journey? saved}) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(geoChannel, (call) async {
      switch (call.method) {
        case 'isLocationServiceEnabled':
          return true;
        case 'checkPermission':
          return LocationPermission.always.index;
        default:
          throw MissingPluginException(call.method);
      }
    });
    messenger.setMockMethodCallHandler(foregroundChannel, (call) async {
      if (call.method == 'checkNotificationPermission') return 0;
      if (call.method == 'isIgnoringBatteryOptimizations') return true;
      throw MissingPluginException(call.method);
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(geoChannel, null);
      messenger.setMockMethodCallHandler(foregroundChannel, null);
    });
    SharedPreferences.setMockInitialValues({});
    repository = LocalStorageRepository(await SharedPreferences.getInstance());
    if (saved != null) await repository.saveActiveJourney(saved);
    location = _Location();
    addTearDown(() async {
      await location.samples.close();
      await location.serviceStatus.close();
    });
    background = _Background();
    provider = JourneyProvider(
      locationService: location,
      routingService: _Routing(),
      alarmService: _Alarm(),
      notificationService: _Notifications(),
      backgroundService: background,
      repository: repository,
    );
    addTearDown(provider.dispose);
    await tester.pump();
    if (saved == null)
      provider.selectDestination(
        Destination(
          name: 'Synthetic stop',
          address: '',
          latitude: 0,
          longitude: 0,
        ),
      );
  }

  Journey savedTrip(Duration age) => Journey(
    destination: Destination(
      name: 'Saved synthetic stop',
      address: '',
      latitude: 0,
      longitude: 0,
    ),
    startTime: DateTime.now().subtract(age),
    startLatitude: 0,
    startLongitude: 0,
    initialDistanceMeters: 7500,
    alertRadiusMeters: 500,
    prepWindowMinutes: 7,
    outcome: JourneyOutcome.inProgress,
  );

  testWidgets('failed saved-journey recovery leaves monitoring off', (
    tester,
  ) async {
    final saved = savedTrip(const Duration(hours: 1));
    await setup(tester, saved: saved);
    background.replies.single.complete(false);
    await tester.pump();
    try {
      expect(provider.isJourneyActive, isFalse);
      expect(provider.status, JourneyStatus.configuring);
      expect(provider.destination?.name, saved.destination.name);
      expect(provider.warningMessage, contains('could not resume'));
      expect(location.trackingStarts, 0);
      expect(location.subscriptions, 0);
      expect((await repository.loadActiveJourney())?.id, saved.id);
      await tester.pump(const Duration(seconds: 46));
      expect(background.updates, 0);
    } finally {
      if (provider.isJourneyActive) await provider.stopJourney();
    }
  });

  testWidgets('saved journey becomes active only after confirmed startup', (
    tester,
  ) async {
    final saved = savedTrip(const Duration(hours: 1));
    await setup(tester, saved: saved);
    try {
      expect(provider.isJourneyActive, isFalse);
      expect(location.trackingStarts, 0);
    } finally {
      background.replies.single.complete(true);
      await tester.pump();
      try {
        expect(provider.isJourneyActive, isTrue);
        expect(provider.journeyStartTime, saved.startTime);
        expect(provider.radiusMeters, 500);
        expect(provider.prepWindowMinutes, 7);
        expect(location.trackingStarts, 1);
      } finally {
        if (provider.isJourneyActive) await provider.stopJourney();
      }
    }
  });

  testWidgets('expired snapshots do not start background recovery', (
    tester,
  ) async {
    await setup(tester, saved: savedTrip(const Duration(hours: 13)));
    expect(background.starts, 0);
    expect(provider.isJourneyActive, isFalse);
    expect(await repository.loadActiveJourney(), isNull);
  });

  testWidgets('rejected foreground startup leaves the journey unarmed', (
    tester,
  ) async {
    await setup(tester);
    final startup = provider.startJourney();
    await tester.pump();
    background.replies.single.complete(false);
    try {
      expect(await startup, isFalse);
      expect(provider.status, JourneyStatus.configuring);
      expect(provider.warningMessage, contains('Start Journey Monitoring'));
      expect(location.trackingStarts, 0);
      expect(location.subscriptions, 0);
      expect(await repository.loadActiveJourney(), isNull);
      await tester.pump(const Duration(seconds: 46));
      expect(background.updates, 0);
    } finally {
      if (provider.isJourneyActive) await provider.stopJourney();
    }
  });

  testWidgets(
    'platform failure allows retry; success alone starts monitoring',
    (tester) async {
      await setup(tester);
      final failure = provider.startJourney();
      await tester.pump();
      background.replies.single.completeError(PlatformException(code: 'start'));
      try {
        expect(await failure, isFalse);
        expect(provider.status, JourneyStatus.configuring);
        expect(location.trackingStarts, 0);
        final retry = provider.startJourney();
        await tester.pump();
        expect(provider.isJourneyActive, isFalse);
        background.replies.last.complete(true);
        expect(await retry, isTrue);
        expect(provider.isJourneyActive, isTrue);
        expect(provider.warningMessage, isNull);
        expect(location.trackingStarts, 1);
        expect(location.subscriptions, 1);
        expect(
          (await repository.loadActiveJourney())?.destination.name,
          'Synthetic stop',
        );
        await tester.pump(const Duration(seconds: 45));
        expect(background.updates, 1);
      } finally {
        if (provider.isJourneyActive) await provider.stopJourney();
      }
    },
  );

  testWidgets('GPS failure warns in both views until an accurate live fix', (
    tester,
  ) async {
    await setup(tester);
    final startup = provider.startJourney();
    await tester.pump();
    background.replies.single.complete(true);
    expect(await startup, isTrue);
    final settings = SettingsProvider(repository);
    addTearDown(settings.dispose);
    try {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: provider),
            ChangeNotifierProvider.value(value: settings),
          ],
          child: const MaterialApp(home: ActiveJourneyScreen()),
        ),
      );
      await tester.pump();
      location.samples.addError(StateError('synthetic GPS provider failure'));
      await tester.pump();
      await tester.pump();
      const warning =
          'Live location is unavailable. Check location access and GPS signal.';
      expect(find.textContaining(warning), findsOneWidget);
      expect(background.latestMonitoringStatus, 'Location updates unavailable');
      expect(background.latestEta, 'ETA unavailable');

      await tester.tap(find.byIcon(Icons.nightlight_round));
      await tester.pump();
      expect(find.text(warning), findsOneWidget);

      location.serviceStatus.add(ServiceStatus.disabled);
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('GPS is off'), findsOneWidget);
      location.serviceStatus.add(ServiceStatus.enabled);
      await tester.pump();
      await tester.pump();
      expect(find.text(warning), findsOneWidget);

      LocationReading sample(bool accurate) => LocationReading(
        position: const LatLng(45, 0),
        accuracy: accurate ? 8 : 250,
        speedMetersPerSec: 5,
        heading: 0,
        timestamp: DateTime.utc(2020),
        isAccurate: accurate,
      );

      location.samples.add(sample(false));
      await tester.pump();
      await tester.pump();
      expect(find.text(warning), findsOneWidget);

      location.samples.add(sample(true));
      await tester.pump();
      await tester.pump();
      expect(find.text(warning), findsNothing);
      expect(background.latestMonitoringStatus, 'Monitoring Active');
      expect(provider.currentPosition, const LatLng(45, 0));
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await provider.stopJourney();
    }
    expect(provider.trackingWarning, isNull);
  });

  testWidgets('rapid repeat taps do not start a second foreground request', (
    tester,
  ) async {
    await setup(tester);
    final first = provider.startJourney();
    final second = provider.startJourney();
    await tester.pump();
    for (final reply in background.replies) {
      reply.complete(false);
    }
    try {
      await first;
      await second;
      expect(background.starts, 1);
      expect(provider.isJourneyActive, isFalse);
    } finally {
      if (provider.isJourneyActive) await provider.stopJourney();
    }
  });
}
