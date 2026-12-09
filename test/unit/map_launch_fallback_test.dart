import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proximity_alarm/services/map_launcher_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  late List<String> attempts;

  void stub(Map<String, Object> outcomes) {
    attempts = [];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      final rawUrl = call.arguments['url'] as String;
      final scheme = Uri.parse(rawUrl).scheme;
      if (call.method == 'canLaunch') return true;
      if (call.method != 'launch') throw MissingPluginException(call.method);
      attempts.add(scheme);
      final result = outcomes[scheme];
      if (result is PlatformException) throw result;
      return result ?? false;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  Future<bool> open() => MapLauncherService.openGoogleMaps(
    latitude: 0.125,
    longitude: 0.25,
    label: 'Synthetic stop',
  );

  test('tries the second native link when the first declines', () async {
    stub({'google.navigation': false, 'geo': true});
    expect(await open(), isTrue);
    expect(attempts, ['google.navigation', 'geo']);
  });

  test('tries HTTPS after both native links decline', () async {
    stub({'google.navigation': false, 'geo': false, 'https': true});
    expect(await open(), isTrue);
    expect(attempts, ['google.navigation', 'geo', 'https']);
  });

  test('does not send a second link after native success', () async {
    stub({'google.navigation': true});
    expect(await open(), isTrue);
    expect(attempts, ['google.navigation']);
  });

  test('reports failure if every link is refused', () async {
    stub({'google.navigation': PlatformException(code: 'not_resolved')});
    expect(await open(), isFalse);
    expect(attempts, ['google.navigation', 'geo', 'https']);
  });
}
