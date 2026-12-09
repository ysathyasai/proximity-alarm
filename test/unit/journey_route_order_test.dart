import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:proximity_alarm/data/models/destination.dart';
import 'package:proximity_alarm/data/repositories/local_storage_repository.dart';
import 'package:proximity_alarm/providers/journey_provider.dart';
import 'package:proximity_alarm/services/alarm_service.dart';
import 'package:proximity_alarm/services/background_monitoring_service.dart';
import 'package:proximity_alarm/services/location_service.dart';
import 'package:proximity_alarm/services/notification_service.dart';
import 'package:proximity_alarm/services/routing_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _origin = LatLng(0, 0);
const _a = LatLng(0, 0.01);
const _b = LatLng(0, 0.02);

class _Location extends Fake implements LocationService {
  @override
  Stream<ServiceStatus> get serviceStatusStream => const Stream.empty();

  @override
  Future<LocationReading?> getCurrentLocation() async => LocationReading(
    position: _origin,
    accuracy: 8,
    speedMetersPerSec: 0,
    heading: 0,
    timestamp: DateTime.utc(2020),
    isAccurate: true,
  );
}

class _Notifications extends Fake implements NotificationService {
  @override
  Stream<String?> get actionStream => const Stream.empty();
}

class _Background extends Fake implements BackgroundMonitoringService {
  @override
  void addDataCallback(Function(Object) callback) {}
}

class _Alarm extends Fake implements AlarmService {}

class _Routing extends Fake implements RoutingService {
  final requests = <LatLng, Completer<RouteResult>>{};

  @override
  Future<RouteResult> getRoute(LatLng origin, LatLng destination) =>
      (requests[destination] = Completer<RouteResult>()).future;

  void deliver(LatLng to, double distance, int minutes) =>
      requests[to]!.complete(
        RouteResult(
          polylinePoints: [_origin, to],
          distanceMeters: distance,
          durationMinutes: minutes,
          isRoadRoute: true,
        ),
      );
}

Destination _stop(String name, LatLng point) => Destination(
  name: name,
  address: '',
  latitude: point.latitude,
  longitude: point.longitude,
);

void main() {
  late JourneyProvider journey;
  late _Routing routing;

  Future<void> setup(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final repository = LocalStorageRepository(
      await SharedPreferences.getInstance(),
    );
    routing = _Routing();
    journey = JourneyProvider(
      locationService: _Location(),
      routingService: routing,
      alarmService: _Alarm(),
      notificationService: _Notifications(),
      backgroundService: _Background(),
      repository: repository,
    );
    addTearDown(journey.dispose);
    await tester.pump();
  }

  testWidgets('slow previous destination cannot overwrite the current route', (
    tester,
  ) async {
    await setup(tester);
    journey.selectDestination(_stop('A', _a));
    journey.selectDestination(_stop('B', _b));

    routing.deliver(_b, 2500, 5);
    await tester.pump();
    expect(journey.routePolyline, [_origin, _b]);

    routing.deliver(_a, 1500, 3);
    await tester.pump();
    expect(journey.destination?.name, 'B');
    expect(journey.routePolyline, [_origin, _b]);
    expect(journey.remainingDistanceMeters, 2500);
    expect(journey.estimatedArrivalMinutes, 5);
    expect(journey.isRoadRoute, isTrue);
  });

  testWidgets('selecting a destination clears the old preview while loading', (
    tester,
  ) async {
    await setup(tester);
    journey.selectDestination(_stop('A', _a));
    routing.deliver(_a, 1500, 3);
    await tester.pump();
    expect(journey.isRoadRoute, isTrue);

    journey.selectDestination(_stop('B', _b));
    expect(journey.routePolyline, isEmpty);
    expect(journey.isRoadRoute, isFalse);
    expect(journey.estimatedArrivalMinutes, 0);
    routing.deliver(_b, 2500, 5);
    await tester.pump();
    expect(journey.routePolyline, [_origin, _b]);
  });

  testWidgets('reset discards unfinished route results', (tester) async {
    await setup(tester);
    journey.selectDestination(_stop('A', _a));
    journey.resetToIdle();

    routing.deliver(_a, 1500, 3);
    await tester.pump();
    expect(journey.status, JourneyStatus.idle);
    expect(journey.destination, isNull);
    expect(journey.routePolyline, isEmpty);
    expect(journey.remainingDistanceMeters, 0);
    expect(journey.estimatedArrivalMinutes, 0);
  });
}
