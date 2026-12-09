import 'package:flutter_test/flutter_test.dart';
import 'package:proximity_alarm/data/models/destination.dart';
import 'package:proximity_alarm/data/repositories/local_storage_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

Destination _station(double latitude, {String? id, String? address}) =>
    Destination(
      id: id,
      name: 'Central Station',
      address: address ?? 'Synthetic branch $latitude',
      latitude: latitude,
      longitude: 0.25,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<LocalStorageRepository> emptyRepository() async {
    SharedPreferences.setMockInitialValues({});
    return LocalStorageRepository.getInstance();
  }

  test('offline recents keep distinct places with the same name', () async {
    final repo = await emptyRepository();
    final first = _station(0.1);
    final second = _station(0.2);
    await repo.addRecentSearch(first);
    await repo.addRecentSearch(second);

    expect((await repo.loadRecentSearches()).map((d) => d.id), [
      second.id,
      first.id,
    ]);

    final again = _station(0.1, address: 'Updated address');
    expect(again.id, isNot(first.id));
    await repo.addRecentSearch(again);
    final recents = await repo.loadRecentSearches();
    expect(recents.map((d) => d.id), [again.id, second.id]);
    expect(recents.first.address, 'Updated address');
  });

  test('the same stored ID replaces its outdated coordinates', () async {
    final repo = await emptyRepository();
    final first = _station(0.1);
    final corrected = first.copyWith(
      name: 'Corrected name',
      latitude: 0.2,
      address: 'Corrected address',
    );
    await repo.addRecentSearch(first);
    await repo.addRecentSearch(corrected);
    final recents = await repo.loadRecentSearches();
    expect(recents.single.id, first.id);
    expect(recents.single.latitude, 0.2);
  });

  test('recent places are newest first and limited to ten', () async {
    final repo = await emptyRepository();
    final places = List.generate(12, (i) => _station(i / 100));
    for (final place in places) {
      await repo.addRecentSearch(place);
    }
    expect(
      (await repo.loadRecentSearches()).map((d) => d.id),
      places.reversed.take(10).map((d) => d.id),
    );
  });
}
