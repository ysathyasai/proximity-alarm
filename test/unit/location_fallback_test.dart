import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proximity_alarm/services/location_service.dart';

const _methods = MethodChannel('flutter.baseflow.com/geolocator');
const _events = EventChannel('flutter.baseflow.com/geolocator_updates');

Map<String, Object> _position(double longitude, double accuracy, int seconds) {
  return {
    'latitude': 0.0,
    'longitude': longitude,
    'accuracy': accuracy,
    'timestamp': DateTime.utc(2020).millisecondsSinceEpoch + seconds * 1000,
  };
}

void main() {
  late LocationService service;
  late TestDefaultBinaryMessenger messenger;
  late List<LocationReading> emitted;
  late List<Object> failures;
  late MockStreamHandlerEventSink updates;

  void stub({Map<String, Object>? live, Object? cached}) {
    messenger.setMockMethodCallHandler(_methods, (call) async {
      switch (call.method) {
        case 'isLocationServiceEnabled':
          return true;
        case 'getCurrentPosition':
          return live ?? (throw PlatformException(code: 'test_unavailable'));
        case 'getLastKnownPosition':
          if (cached is PlatformException) throw cached;
          return cached;
        default:
          throw MissingPluginException(call.method);
      }
    });
  }

  void setup(WidgetTester tester) {
    messenger = tester.binding.defaultBinaryMessenger;
    service = LocationService();
    emitted = [];
    failures = [];
    messenger.setMockStreamHandler(
      _events,
      MockStreamHandler.inline(
        onListen: (_, sink) {
          updates = sink;
        },
      ),
    );
    final subscription = service.locationStream.listen(
      emitted.add,
      onError: failures.add,
    );
    addTearDown(() async {
      await subscription.cancel();
      service.dispose();
      await tester.pump();
    });
  }

  testWidgets('a coarse cache fix cannot block the first live GPS update', (
    tester,
  ) async {
    setup(tester);
    stub(cached: _position(1, 2500, 0));
    expect((await service.getCurrentLocation())?.isAccurate, isFalse);
    service.startTracking();
    await tester.pump();
    updates.success(_position(0, 8, 2));
    await tester.pump();
    expect(emitted.map((x) => x.position.longitude), [0.0]);
  });

  testWidgets('an accurate cache does not replace the live jump baseline', (
    tester,
  ) async {
    setup(tester);
    stub(live: _position(0, 8, 0));
    expect((await service.getCurrentLocation())?.isAccurate, isTrue);
    stub(cached: _position(1, 8, 1));
    expect((await service.getCurrentLocation())?.position.longitude, 1);
    service.startTracking();
    await tester.pump();
    updates.success(_position(1, 8, 2)); // Implausible jump from live fix.
    updates.success(_position(0.0001, 8, 3)); // About 11 m in three seconds.
    await tester.pump();
    expect(emitted.map((x) => x.position.longitude), [0.0001]);
  });

  testWidgets('position stream surfaces an error and still forwards recovery', (
    tester,
  ) async {
    setup(tester);
    service.startTracking();
    await tester.pump();
    updates.error(code: 'synthetic_gps_error');
    await tester.pump();
    expect(failures, hasLength(1));
    expect(emitted, isEmpty);

    updates.success(_position(0, 8, 3));
    await tester.pump();
    expect(emitted, hasLength(1));
  });

  testWidgets('invalid GPS data cannot displace a usable live fix', (
    tester,
  ) async {
    setup(tester);
    service.startTracking();
    await tester.pump();
    updates.success(_position(0, 0, 1)..['has_accuracy'] = true);
    updates.success(_position(0.0001, 0, 2)..['has_accuracy'] = false);
    updates.success(_position(0.0002, double.nan, 3));
    updates.success(_position(0.0003, -1, 4));
    updates.success(_position(double.nan, 8, 5));
    updates.success(_position(181, 8, 6));
    updates.success(_position(0.0001, 8, 7));
    await tester.pump();

    expect(failures, isEmpty);
    expect(emitted.map((x) => x.position.longitude), [0.0, 0.0001]);
    expect(service.lastValidReading?.position.longitude, 0.0001);
  });

  testWidgets(
    'bad coordinates from either lookup are not returned for display',
    (tester) async {
      setup(tester);
      stub(live: _position(0, 8, 0)..['latitude'] = 91.0);
      expect(await service.getCurrentLocation(), isNull);
      expect(service.lastValidReading, isNull);
      stub(cached: _position(double.infinity, 8, 0));
      expect(await service.getCurrentLocation(), isNull);
    },
  );

  testWidgets('unmeasured accuracy is not trusted for a direct fix', (
    tester,
  ) async {
    setup(tester);
    stub(live: _position(0, 0, 0)..['has_accuracy'] = false);
    expect((await service.getCurrentLocation())?.isAccurate, isFalse);
    expect(service.lastValidReading, isNull);
  });

  testWidgets('unavailable live and cached fixes return no reading', (
    tester,
  ) async {
    setup(tester);
    stub(cached: PlatformException(code: 'test_cache_unavailable'));
    expect(await service.getCurrentLocation(), isNull);
    expect(service.lastValidReading, isNull);
  });
}
