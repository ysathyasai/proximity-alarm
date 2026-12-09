import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:proximity_alarm/data/models/destination.dart';
import 'package:proximity_alarm/data/models/journey.dart';
import 'package:proximity_alarm/data/repositories/local_storage_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _history = 'proximity_alarm_journey_history';

Journey _trip(String id) => Journey(
  id: id,
  destination: Destination(
    name: 'Synthetic stop',
    address: '',
    latitude: 0,
    longitude: 0,
  ),
  startTime: DateTime.utc(2020),
  startLatitude: 0,
  startLongitude: 0,
  initialDistanceMeters: 1200,
  alertRadiusMeters: 300,
  prepWindowMinutes: 5,
);

String _mixedHistory() => jsonEncode([
  _trip('newer').toJson(),
  {'destination': false},
  null,
  _trip('older').toJson(),
]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'reading history preserves valid neighbors without rewriting storage',
    () async {
      final raw = _mixedHistory();
      SharedPreferences.setMockInitialValues({_history: raw});
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalStorageRepository(prefs);

      expect((await repo.loadJourneyHistory()).map((trip) => trip.id), [
        'newer',
        'older',
      ]);
      expect(prefs.getString(_history), raw);
    },
  );

  test('appending a journey retains valid existing journeys', () async {
    SharedPreferences.setMockInitialValues({_history: _mixedHistory()});
    final repo = await LocalStorageRepository.getInstance();

    await repo.addJourneyToHistory(_trip('just-added'));
    expect((await repo.loadJourneyHistory()).map((trip) => trip.id), [
      'just-added',
      'newer',
      'older',
    ]);
  });

  for (final raw in <Object>['{', '{"not":"a history list"}', 42]) {
    test('unreadable history returns empty without changing $raw', () async {
      SharedPreferences.setMockInitialValues({_history: raw});
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalStorageRepository(prefs);

      expect(await repo.loadJourneyHistory(), isEmpty);
      expect(prefs.get(_history), raw);
    });
  }
}
